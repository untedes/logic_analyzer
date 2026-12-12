`timescale 1ns/1ps

// ---------- sim-only UART TX model (8N1, LSB first, idle high) ----------
module uart_model #(parameter real BIT_NS = 163.0) (output reg tx = 1'b1);
    task send_byte(input [7:0] d, input integer gap_bits);
        integer i;
        begin
            tx = 1'b0; #(BIT_NS);                          // start bit
            for (i = 0; i < 8; i = i + 1) begin
                tx = d[i]; #(BIT_NS);                      // data, LSB first
            end
            tx = 1'b1; #(BIT_NS * (1 + gap_bits));         // stop bit + idle gap
        end
    endtask
endmodule

module tb;
    localparam N = 8192;

    // two unrelated clocks: capture side (100 MHz) and readback side (50 MHz)
    reg clock = 0, pclock = 0;
    always #5  clock  = ~clock;
    always #10 pclock = ~pclock;

    // ---- raw async inputs ----
    wire a_raw, b_raw, c_raw;         // three UARTs
    reg  d_raw = 1, e_raw = 1, f_raw = 1, g_raw = 1;   // idle
    reg  h_raw = 0;                   // 1 MHz square wave
    always #500 h_raw = ~h_raw;

    uart_model #(.BIT_NS(163.0)) u_a (.tx(a_raw));   // ch a: "Hello"
    uart_model #(.BIT_NS(163.0)) u_b (.tx(b_raw));   // ch b: "OK\r\n"
    uart_model #(.BIT_NS(81.5))  u_c (.tx(c_raw));   // ch c: 2x faster baud

    // ---- DUT chain ----
    wire a3, b3, c3, d3, e3, f3, g3, h3;
    input_sync sync (
        .a(a_raw), .b(b_raw), .c(c_raw), .d(d_raw),
        .e(e_raw), .f(f_raw), .g(g_raw), .h(h_raw),
        .clock(clock),
        .a3(a3), .b3(b3), .c3(c3), .d3(d3),
        .e3(e3), .f3(f3), .g3(g3), .h3(h3)
    );

    reg         start    = 0;
    reg  [12:0] read_ptr = 0;
    wire        ready;
    wire [7:0]  data;                 // data = {a,b,c,d,e,f,g,h}: a = bit 7 ... h = bit 0

    sampler dut (
        .clock(clock), .pclock(pclock),
        .a(a3), .b(b3), .c(c3), .d(d3), .e(e3), .f(f3), .g(g3), .h(h3),
        .start(start), .ready(ready),
        .read_ptr(read_ptr), .data(data)
    );

    // ---- readback storage + independent golden reference ----
    reg [7:0] cap    [0:N-1];
    reg [7:0] golden [0:N-1];
    reg       running = 0;
    integer   gi = 0, errors = 0, i;

    // mirrors the sampler's timing without using any of its internals
    always @(posedge clock) begin
        if (start && !running) begin
            running <= 1; gi <= 0;
        end else if (running) begin
            golden[gi] <= {a3, b3, c3, d3, e3, f3, g3, h3};
            gi <= gi + 1;
            if (gi == N-1) running <= 0;
        end
    end

    // ---- software UART decoder on the captured samples ----
    // ch = bit index in data (a=7 ... h=0), bit_smp = samples per bit
    task decode(input integer ch, input real bit_smp,
                output reg [63:0] got, output integer n);
        integer i, k, p;
        reg [7:0] b;
        reg [7:0] w;
        reg prev, cur;
        begin
            got = 0; n = 0; i = 1;
            while (i < N) begin
                w = cap[i-1]; prev = w[ch];
                w = cap[i];   cur  = w[ch];
                if (prev && !cur) begin                         // start edge
                    for (k = 1; k <= 8; k = k + 1) begin
                        p = i + $rtoi((k + 0.5) * bit_smp);     // middle of data bit k
                        if (p < N) begin w = cap[p]; b[k-1] = w[ch]; end
                    end
                    got = {got[55:0], b};
                    n = n + 1;
                    $display("  ch bit%0d frame %0d @sample %4d: 0x%02h '%c'",
                             ch, n, i, b, (b >= 32 && b < 127) ? b : ".");
                    i = i + $rtoi(9.5 * bit_smp);               // skip to stop bit
                end
                i = i + 1;
            end
        end
    endtask

    // count rising edges on one channel
    function integer rising_edges(input integer ch);
        integer j; reg [7:0] w0, w1;
        begin
            rising_edges = 0;
            for (j = 1; j < N; j = j + 1) begin
                w0 = cap[j-1]; w1 = cap[j];
                if (!w0[ch] && w1[ch]) rising_edges = rising_edges + 1;
            end
        end
    endfunction

    reg [63:0] ga, gb, gc;
    integer    na, nb, nc, nh, idle_bad;

    initial begin
        $dumpfile("tb.vcd");
        $dumpvars(0, tb);

        #200;
        @(negedge clock) start = 1;
        @(negedge clock) start = 0;

        fork
            begin                                   // ch a
                #300;
                u_a.send_byte("H", 6); u_a.send_byte("e", 6); u_a.send_byte("l", 6);
                u_a.send_byte("l", 6); u_a.send_byte("o", 6);
            end
            begin                                   // ch b
                #1200;
                u_b.send_byte("O", 6); u_b.send_byte("K", 6);
                u_b.send_byte(8'h0D, 6); u_b.send_byte(8'h0A, 6);
            end
            begin                                   // ch c (fast baud)
                #2000;
                u_c.send_byte(8'h55, 8); u_c.send_byte(8'hAA, 8);
                u_c.send_byte(8'h00, 8); u_c.send_byte(8'hFF, 8);
            end
            begin                                   // start pulse in the middle of a capture:
                #5000;                              // must be ignored
                start = 1; #4000; start = 0;
            end
        join

        wait (ready === 1'b1);

        // readback on pclock: data is registered, so 1 pclock of latency
        for (i = 0; i < N; i = i + 1) begin
            @(negedge pclock) read_ptr = i;
            @(negedge pclock) cap[i] = data;
        end

        // check 1: stored samples == what was really on the pins
        for (i = 0; i < N; i = i + 1)
            if (cap[i] !== golden[i]) begin
                errors = errors + 1;
                if (errors < 10)
                    $display("MISMATCH @%0d: cap=%b golden=%b", i, cap[i], golden[i]);
            end
        $display("sampler check: %0d mismatches out of %0d", errors, N);

        // check 2: UART bytes recoverable from the capture
        $display("channel a (bit 7):");  decode(7, 16.3, ga, na);
        $display("channel b (bit 6):");  decode(6, 16.3, gb, nb);
        $display("channel c (bit 5):");  decode(5,  8.15, gc, nc);
        $display("a: %0d frames, %s", na, (na==5 && ga[39:0]=="Hello")      ? "PASS" : "FAIL");
        $display("b: %0d frames, %s", nb, (nb==4 && gb[31:0]==32'h4F4B0D0A) ? "PASS" : "FAIL");
        $display("c: %0d frames, %s", nc, (nc==4 && gc[31:0]==32'h55AA00FF) ? "PASS" : "FAIL");

        // check 3: 1 MHz square on h => about 81 rising edges in 81.92 us
        nh = rising_edges(0);
        $display("h: %0d rising edges, %s", nh, (nh >= 80 && nh <= 83) ? "PASS" : "FAIL");

        // check 4: d,e,f,g must be idle-high the whole capture (after sync settles)
        idle_bad = 0;
        for (i = 8; i < N; i = i + 1)
            if (cap[i][4:1] !== 4'b1111) idle_bad = idle_bad + 1;
        $display("d-g idle: %0d bad samples, %s", idle_bad, idle_bad == 0 ? "PASS" : "FAIL");
        #1000;

        $finish;
    end
endmodule
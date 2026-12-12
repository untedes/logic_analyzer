module starter (
    input wire clock,
    input wire button1, button2,
    output reg start = 0,

    input wire a,b,c,d,
    output reg [3:0] conf = 0
);
    // Trigger registers/wires
    wire [3:0] channels;
    reg  [3:0] previous;
    wire current_bit;
    wire previous_bit;
    wire trigger;

    // Button debounce and sync
    reg rs1 = 0, rs2 = 0, rs2_prev = 0;
    reg rs3 = 0, rs4 = 0, rs4_prev = 0;
    reg [31:0] count1 = 0;
    reg [31:0] count2 = 0;
    reg [31:0] limit = 108_000_000;
    reg starter_begin = 0;

    // Button SYNC and Trigger configuration.
    always @ (posedge clock) begin
        rs1 <= button1;
        rs2 <= rs1;
        rs2_prev <= rs2;
        if (count1 < limit) count1 <= count1 + 1;
        if ((!rs2_prev && rs2) && count1 == limit) begin
            conf <= conf + 1;
            count1 <= 0;
        end
        rs3 <= button2;
        rs4 <= rs3;
        rs4_prev <= rs4;
        if (count2 < limit) count2 <= count2 + 1;
        if ((!rs4_prev && rs4) && count1 == limit) begin
            starter_begin <= 1;
            count2 <= 0;
        end
        if (trigger && starter_begin) starter_begin <= 0;
    end

    // Trigger logic
    
    assign channels = {d,c,b,a};
    assign current_bit  = channels[conf[1:0]];
    assign previous_bit = previous[conf[1:0]];
    assign trigger = conf[3] ? (previous_bit && !current_bit) : (!previous_bit && current_bit);

    always @(posedge clock) begin
        previous <= channels;
        start <= trigger && starter_begin;
    end

endmodule

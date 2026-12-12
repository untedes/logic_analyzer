module sampler(
    input wire clock, pclock,
    input wire a, b, c, d,
    input wire start,
    output reg ready = 1'b0,
    input wire [13:0] read_ptr,
    output reg [3:0] data
);
    reg [3:0] sample_mem [0:16383];
    reg [13:0] ptr = 14'd0;
    reg state = 1'b0;

    localparam IDLE = 1'b0;
    localparam SAMPLE = 1'b1;

    always @ (posedge clock) begin
        case (state)
            IDLE: begin
                if (start) begin
                    state <= SAMPLE;
                    ptr <= 0;
                    ready <= 0;
                end
            end
            SAMPLE: begin
                sample_mem[ptr] <= {a,b,c,d};
                if (ptr == 14'd16383) begin
                    state <= IDLE;
                    ready <= 1;
                end
                else begin
                    ptr <= ptr + 1;
                end
            end
        endcase
    end

    always @ (posedge pclock) begin
        data <= sample_mem[read_ptr];
    end

endmodule

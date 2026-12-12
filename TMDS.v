module tmds (

    input wire i_clk, i_rst,
    input wire [7:0] i_d,
    output reg [9:0] o_d,
    input wire [1:0] i_c,
    input wire       i_de
);

    wire [3:0] num1;
    wire       use_xnor;

    assign num1     = {i_d[0]} + {i_d[1]} + {i_d[2]} + {i_d[3]} + {i_d[4]} + {i_d[5]} + {i_d[6]} + {i_d[7]};
    assign use_xnor = (num1 > 4) ||  ((num1 == 4) && !i_d[0]);

    wire [8:0] mid_d;
    
    assign mid_d[0] = i_d[0];
    assign mid_d[1] = use_xnor ? ~(mid_d[0] ^ i_d[1]) : (mid_d[0] ^ i_d[1]);
    assign mid_d[2] = use_xnor ? ~(mid_d[1] ^ i_d[2]) : (mid_d[1] ^ i_d[2]);
    assign mid_d[3] = use_xnor ? ~(mid_d[2] ^ i_d[3]) : (mid_d[2] ^ i_d[3]);
    assign mid_d[4] = use_xnor ? ~(mid_d[3] ^ i_d[4]) : (mid_d[3] ^ i_d[4]);
    assign mid_d[5] = use_xnor ? ~(mid_d[4] ^ i_d[5]) : (mid_d[4] ^ i_d[5]);
    assign mid_d[6] = use_xnor ? ~(mid_d[5] ^ i_d[6]) : (mid_d[5] ^ i_d[6]);
    assign mid_d[7] = use_xnor ? ~(mid_d[6] ^ i_d[7]) : (mid_d[6] ^ i_d[7]);
    assign mid_d[8] = ~use_xnor;

    wire        [3:0] mid1 = {mid_d[0]} + {mid_d[1]} + {mid_d[2]} + {mid_d[3]} + {mid_d[4]} + {mid_d[5]} + {mid_d[6]} + {mid_d[7]};
    wire signed [4:0] diff =$signed({mid1, 1'b0}) - 8'sd8;

    reg signed [4:0] cnt = 5'sd0;

    always @(posedge i_clk) begin
        if (i_rst) begin
            cnt <= 5'sd0;
            o_d <= 10'b1101010100;
        end else if (!i_de) begin
            cnt <= 5'sd0;
            case (i_c)
                2'b00: o_d <= 10'b1101010100;
                2'b01: o_d <= 10'b0010101011;
                2'b10: o_d <= 10'b0101010100;
                2'b11: o_d <= 10'b1010101011;
            endcase
        end else if (cnt == 5'sd0 || diff == 5'sd0) begin
            o_d <= {~mid_d[8], mid_d[8], mid_d[8] ? mid_d[7:0] : ~mid_d[7:0]};
            cnt <= mid_d[8] ? (cnt + diff) : (cnt - diff);
        end else if ((cnt > 5'sd0 && diff > 5'sd0) || (cnt < 5'sd0 && diff < 5'sd0)) begin
            o_d <= {1'b1, mid_d[8], ~mid_d[7:0]};
            cnt <= cnt + (mid_d[8] ? 5'sd2 : 5'sd0) - diff;
        end else begin
            o_d <= {1'b0, mid_d[8], mid_d[7:0]};
            cnt <= cnt - (mid_d[8] ? 5'sd0 : 5'sd2) + diff;
        end
    end

endmodule

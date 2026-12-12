module TMDS(

    input wire clock,

    input wire [7:0] comp,
    output reg [9:0] color
);

    wire [3:0] ones;
    // XNOR
    wire type1;

    assign ones = {comp[0]} + {comp[1]} + {comp[2]} + {comp[3]} + {comp[4]} + {comp[5]} + {comp[6]} + {comp[7]};
    assign type1 = (ones > 4) ||  ((ones == 4) && !comp[0]);
    
    always @ (posedge clock) begin
        
    end
endmodule
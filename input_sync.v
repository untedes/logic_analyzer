module input_sync(
    input wire a, b, c, d,
    input wire clock,
    output reg a3, b3, c3, d3
);

    reg a1, a2;
    reg b1, b2;
    reg c1, c2;
    reg d1, d2;

    always @ (posedge clock) begin
        a1 <= a;
        a2 <= a1;
        a3 <= a2;

        b1 <= b;
        b2 <= b1;
        b3 <= b2;

        c1 <= c;
        c2 <= c1;
        c3 <= c2;

        d1 <= d;
        d2 <= d1;
        d3 <= d2;
    end
    
endmodule
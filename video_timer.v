module video_timer (
    input wire clock,
    input wire reset,

    output reg [9:0] pixel_x,
    output reg [9:0] pixel_y,

    output wire hsync,
    output wire vsync,
    output wire de
);

    always @(posedge clock) begin
        if (reset) begin
            pixel_x <= 0;
            pixel_y <= 0;
        end
        else if (pixel_x == 857) begin
            pixel_x <= 0;

            if (pixel_y == 524)
                pixel_y <= 0;
            else
                pixel_y <= pixel_y + 1;
        end
        else begin
            pixel_x <= pixel_x + 1;
        end
    end

    // Refresh sync
    assign hsync = !(pixel_x >= 736 && pixel_x < 798);
    assign vsync = !(pixel_y >= 489 && pixel_y < 495);
    assign de = (pixel_x < 720 && pixel_y < 480);

endmodule
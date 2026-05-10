`timescale 1ns / 1ps
//
// vga_timing.v — 640x480 @ 60 Hz VGA timing generator
//
// Pixel clock: 25 MHz (100 MHz / 4)
// H: 640 + 16 + 96 + 48 = 800
// V: 480 + 10 + 2 + 33  = 525
//

module vga_timing(
    input  wire       clk25,      // 25 MHz pixel clock
    input  wire       rst,
    output reg  [9:0] h_cnt,      // 0..799
    output reg  [9:0] v_cnt,      // 0..524
    output wire       active,     // high during visible area
    output wire       hsync,
    output wire       vsync
);

    // H: 640 visible | 16 FP | 96 sync | 48 BP
    // V: 480 visible | 10 FP | 2  sync | 33 BP
    always @(posedge clk25 or posedge rst) begin
        if (rst) begin
            h_cnt <= 10'd0;
            v_cnt <= 10'd0;
        end else begin
            if (h_cnt == 10'd799) begin
                h_cnt <= 10'd0;
                if (v_cnt == 10'd524)
                    v_cnt <= 10'd0;
                else
                    v_cnt <= v_cnt + 10'd1;
            end else
                h_cnt <= h_cnt + 10'd1;
        end
    end

    assign active = (h_cnt < 640) && (v_cnt < 480);
    assign hsync  = ~(h_cnt >= 656 && h_cnt < 752);
    assign vsync  = ~(v_cnt >= 490 && v_cnt < 492);

endmodule

`timescale 1ns / 1ps

module i2s_tx(
    input  wire               clk_audio,
    input  wire               rst,
    input  wire               bclk,
    input  wire               lrck,
    input  wire signed [23:0] left_sample,
    input  wire signed [23:0] right_sample,
    output reg                sdout
);

    reg bclk_d;
    reg lrck_d;

    reg [5:0]  bit_cnt;
    reg [31:0] shift_reg;
    reg        current_channel;

    wire bclk_fall;
    wire lrck_edge;

    assign bclk_fall = (bclk_d == 1'b1 && bclk == 1'b0);
    assign lrck_edge = (lrck_d != lrck);

    always @(posedge clk_audio or posedge rst) begin
        if (rst) begin
            bclk_d          <= 1'b0;
            lrck_d          <= 1'b0;
            bit_cnt         <= 6'd0;
            shift_reg       <= 32'd0;
            sdout           <= 1'b0;
            current_channel <= 1'b0;
        end else begin
            bclk_d <= bclk;
            lrck_d <= lrck;

            if (lrck_edge) begin
                bit_cnt <= 6'd0;

                if (lrck == 1'b0) begin
                    shift_reg       <= {left_sample, 8'd0};
                    current_channel <= 1'b0;
                end else begin
                    shift_reg       <= {right_sample, 8'd0};
                    current_channel <= 1'b1;
                end
            end else if (bclk_fall) begin
                sdout     <= shift_reg[31];
                shift_reg <= {shift_reg[30:0], 1'b0};

                if (bit_cnt < 6'd31)
                    bit_cnt <= bit_cnt + 6'd1;
                else
                    bit_cnt <= 6'd0;
            end
        end
    end

endmodule
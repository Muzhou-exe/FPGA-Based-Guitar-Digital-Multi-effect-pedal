`timescale 1ns / 1ps

module i2s_rx(
    input  wire               clk_audio,
    input  wire               rst,
    input  wire               bclk,
    input  wire               lrck,
    input  wire               sdin,

    output reg signed [23:0]  left_sample,
    output reg signed [23:0]  right_sample,
    output reg                sample_valid
);

    reg bclk_d;
    reg lrck_d;

    reg [5:0]  bit_cnt;
    reg [31:0] shift_reg;

    wire bclk_rise;
    wire lrck_edge;

    assign bclk_rise = (~bclk_d) & bclk;
    assign lrck_edge = (lrck_d != lrck);

    always @(posedge clk_audio or posedge rst) begin
        if (rst) begin
            bclk_d       <= 1'b0;
            lrck_d       <= 1'b0;
            bit_cnt      <= 6'd0;
            shift_reg    <= 32'd0;
            left_sample  <= 24'sd0;
            right_sample <= 24'sd0;
            sample_valid <= 1'b0;
        end else begin
            bclk_d       <= bclk;
            lrck_d       <= lrck;
            sample_valid <= 1'b0;

            if (lrck_edge) begin
                bit_cnt <= 6'd0;

                                if (lrck == 1'b1) begin
                                    left_sample <= shift_reg[30:7]; 
                                end else begin
                                    right_sample <= shift_reg[30:7];
                                    sample_valid <= 1'b1;
                                end

                shift_reg <= 32'd0;
            end
            else if (bclk_rise) begin
                shift_reg <= {shift_reg[30:0], sdin};

                if (bit_cnt < 6'd31)
                    bit_cnt <= bit_cnt + 6'd1;
            end
        end
    end

endmodule
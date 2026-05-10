`timescale 1ns / 1ps
// 2nd-order Butterworth LPF, fc=9kHz @ fs=48kHz, Direct Form II Transposed.
// Coeffs Q1.17, sample Q1.23, state 48-bit, out = acc[40:17] saturated.

module lpf_biquad(
    input  wire               clk,
    input  wire               rst,
    input  wire               sample_valid,
    input  wire signed [23:0] sample_in,
    output wire signed [23:0] sample_out
);

    localparam signed [17:0] B0 =  18'sd24471;
    localparam signed [17:0] B1 =  18'sd48942;
    localparam signed [17:0] B2 =  18'sd24471;
    localparam signed [17:0] A1 = -18'sd60674;
    localparam signed [17:0] A2 =  18'sd27480;

    reg signed [47:0] w1, w2;

    wire signed [41:0] b0_x = sample_in * B0;
    wire signed [41:0] b1_x = sample_in * B1;
    wire signed [41:0] b2_x = sample_in * B2;

    wire signed [47:0] y_full = {{6{b0_x[41]}}, b0_x} + w1;

    wire y_ovf = (y_full[47:40] != {8{y_full[40]}});
    wire signed [23:0] y_sat = y_ovf ?
        (y_full[47] ? 24'sh800000 : 24'sh7FFFFF) : y_full[40:17];

    wire signed [41:0] a1_y = y_sat * A1;
    wire signed [41:0] a2_y = y_sat * A2;

    assign sample_out = y_sat;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            w1 <= 48'sd0;
            w2 <= 48'sd0;
        end else if (sample_valid) begin
            w1 <= {{6{b1_x[41]}}, b1_x} - {{6{a1_y[41]}}, a1_y} + w2;
            w2 <= {{6{b2_x[41]}}, b2_x} - {{6{a2_y[41]}}, a2_y};
        end
    end

endmodule

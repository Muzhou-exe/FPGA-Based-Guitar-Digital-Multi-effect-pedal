`timescale 1ns / 1ps

module one_pulse(
    input  wire clk,
    input  wire rst,
    input  wire in_sig,
    output reg  pulse_out
);

    reg in_dly;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            in_dly    <= 1'b0;
            pulse_out <= 1'b0;
        end else begin
            pulse_out <= in_sig & ~in_dly;
            in_dly    <= in_sig;
        end
    end

endmodule
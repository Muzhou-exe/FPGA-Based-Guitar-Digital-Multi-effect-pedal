`timescale 1ns / 1ps

module test_tone(
    input  wire        clk_sample,     // 48kHz sample strobe domain
    input  wire        rst,
    input  wire        sample_tick,    // one pulse per new sample
    output reg signed [23:0] sample_out
);

    reg signed [23:0] phase_acc;

    always @(posedge clk_sample or posedge rst) begin
        if (rst) begin
            phase_acc  <= 24'sd0;
            sample_out <= 24'sd0;
        end else begin
            if (sample_tick) begin
                phase_acc  <= phase_acc + 24'sd200000;
                sample_out <= phase_acc;
            end
        end
    end

endmodule
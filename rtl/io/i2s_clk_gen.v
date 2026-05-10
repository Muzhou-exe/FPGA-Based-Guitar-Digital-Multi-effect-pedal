`timescale 1ns / 1ps

module i2s_clk_gen(
    input  wire clk_audio,
    input  wire rst,
    output reg  bclk,
    output reg  lrck
);

    reg [7:0] cnt;

    always @(posedge clk_audio or posedge rst) begin
        if (rst) begin
            cnt  <= 8'd0;
            bclk <= 1'b0;
            lrck <= 1'b0;
        end else begin
            if (cnt == 8'd255)
                cnt <= 8'd0;
            else
                cnt <= cnt + 8'd1;

            // MCLK / 4 = BCLK
            bclk <= cnt[1];

            // MCLK / 256 = LRCK
            lrck <= cnt[7];
        end
    end

endmodule
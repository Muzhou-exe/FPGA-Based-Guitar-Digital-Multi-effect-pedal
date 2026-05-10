`timescale 1ns / 1ps

module debounce(
    input  wire clk,
    input  wire rst,
    input  wire noisy_in,
    output reg  clean_out
);

    reg [19:0] cnt;
    reg sync0, sync1;
    reg stable_state;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            sync0 <= 1'b0;
            sync1 <= 1'b0;
        end else begin
            sync0 <= noisy_in;
            sync1 <= sync0;
        end
    end

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            cnt          <= 20'd0;
            stable_state <= 1'b0;
            clean_out    <= 1'b0;
        end else begin
            if (sync1 == stable_state) begin
                cnt <= 20'd0;
            end else begin
                cnt <= cnt + 20'd1;
                if (cnt == 20'hFFFFF) begin
                    stable_state <= sync1;
                    clean_out    <= sync1;
                    cnt          <= 20'd0;
                end
            end
        end
    end

endmodule
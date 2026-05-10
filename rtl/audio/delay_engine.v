`timescale 1ns / 1ps
// 32768-sample BRAM delay (~667ms @ 48kHz). 50% feedback, 50% wet/dry.

module delay_engine(
    input  wire               clk,
    input  wire               rst,
    input  wire               sample_valid,
    input  wire signed [23:0] sample_in,
    input  wire [14:0]        delay_time,
    input  wire               enable,
    output reg  signed [23:0] sample_out
);

    reg [14:0] wr_ptr;
    wire [14:0] rd_ptr = wr_ptr - delay_time;

    (* ram_style = "block" *) reg [23:0] delay_buf [0:32767];
    reg signed [23:0] rd_data;
    reg        buf_we;
    reg [23:0] buf_wd;

    always @(posedge clk) begin
        if (buf_we) delay_buf[wr_ptr] <= buf_wd;
        rd_data <= $signed(delay_buf[rd_ptr]);
    end

    function signed [23:0] sat24;
        input signed [31:0] v;
        begin
            if (v > 32'sd8388607)       sat24 = 24'sh7FFFFF;
            else if (v < -32'sd8388608) sat24 = 24'sh800000;
            else                        sat24 = v[23:0];
        end
    endfunction

    reg [1:0] phase;
    reg signed [23:0] in_hold;

    wire signed [23:0] fb = rd_data >>> 1;
    wire signed [31:0] wr_sum  = {{8{in_hold[23]}}, in_hold} + {{8{fb[23]}}, fb};
    wire signed [31:0] mix_sum = {{8{in_hold[23]}}, in_hold} + {{8{rd_data[23]}}, rd_data};

    always @(posedge clk) begin
        if (rst) begin
            phase      <= 2'd0;
            wr_ptr     <= 15'd0;
            in_hold    <= 24'sd0;
            sample_out <= 24'sd0;
            buf_we     <= 1'b0;
        end else begin
            buf_we <= 1'b0;

            case (phase)
                2'd0: begin
                    if (sample_valid) begin
                        in_hold <= sample_in;
                        phase   <= 2'd1;
                    end
                end

                2'd1: phase <= 2'd2;

                2'd2: begin
                    if (enable) begin
                        buf_we     <= 1'b1;
                        buf_wd     <= sat24(wr_sum);
                        sample_out <= sat24(mix_sum >>> 1);
                    end else begin
                        buf_we     <= 1'b1;
                        buf_wd     <= in_hold;
                        sample_out <= in_hold;
                    end
                    wr_ptr <= wr_ptr + 15'd1;
                    phase  <= 2'd0;
                end

                default: phase <= 2'd0;
            endcase
        end
    end

endmodule

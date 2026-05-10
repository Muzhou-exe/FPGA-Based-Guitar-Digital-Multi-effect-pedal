`timescale 1ns / 1ps
// 252-tap FIR cabinet IR. sample=Q1.23, coeff=Q1.17, acc=48b, out=acc[40:17].
// Pipeline: issue addr -> 2 cycle BRAM/ROM read -> MAC. 252 taps fit in 256 clk_audio/sample.

module ir_engine #(
    parameter N_TAPS = 252
)(
    input  wire               clk,
    input  wire               rst,
    input  wire               sample_valid,
    input  wire signed [23:0] sample_in,
    output reg  signed [23:0] sample_out,
    output reg                done
);

    localparam S_IDLE = 2'd0,
               S_RUN  = 2'd1,
               S_DONE = 2'd2;
    reg [1:0] state;
    reg [8:0] cnt;
    reg [7:0] wr_ptr;

    (* ram_style = "block" *) reg [23:0] sample_buf [0:255];
    reg signed [23:0] samp_pipe1, samp_pipe2;  // align with ROM 2-cycle latency

    wire [7:0]  coeff_addr;
    wire [17:0] coeff_douta;
    wire signed [17:0] coeff_signed = coeff_douta;

    reg signed [47:0] acc;

    (* use_dsp48 = "yes" *)
    wire signed [41:0] product = samp_pipe2 * coeff_signed;
    wire signed [47:0] product_ext = {{6{product[41]}}, product};
    wire               mac_valid = (state == S_RUN) && (cnt >= 9'd2);

    wire [7:0] rd_addr    = wr_ptr - 8'd1 - cnt[7:0];
    assign     coeff_addr = (cnt[8:0] < N_TAPS) ? cnt[7:0] : 8'd0;

    always @(posedge clk) begin
        samp_pipe1 <= $signed(sample_buf[rd_addr]);
        samp_pipe2 <= samp_pipe1;
    end

    wire sat_overflow = (acc[47:40] != {8{acc[40]}});
    wire signed [23:0] saturated = sat_overflow ?
        (acc[47] ? 24'sh800000 : 24'sh7FFFFF) : acc[40:17];

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state      <= S_IDLE;
            cnt        <= 9'd0;
            wr_ptr     <= 8'd0;
            acc        <= 48'sd0;
            sample_out <= 24'sd0;
            done       <= 1'b0;
        end else begin
            case (state)
                S_IDLE: begin
                    done <= 1'b0;
                    if (sample_valid) begin
                        sample_buf[wr_ptr] <= sample_in;
                        wr_ptr <= wr_ptr + 8'd1;
                        acc    <= 48'sd0;
                        cnt    <= 9'd0;
                        state  <= S_RUN;
                    end
                end

                S_RUN: begin
                    cnt <= cnt + 9'd1;
                    if (mac_valid)
                        acc <= acc + product_ext;
                    if (cnt == (N_TAPS + 9'd1))
                        state <= S_DONE;
                end

                S_DONE: begin
                    sample_out <= saturated;
                    done       <= 1'b1;
                    state      <= S_IDLE;
                end

                default: state <= S_IDLE;
            endcase
        end
    end

    ir_coeff_rom u_coeff_rom (
        .clka  (clk),
        .addra (coeff_addr),
        .douta (coeff_douta)
    );

endmodule
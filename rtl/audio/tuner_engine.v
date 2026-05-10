`timescale 1ns / 1ps
// Chromatic tuner: DC removal -> 25% Schmitt -> zero-cross period
//                  -> EMA with outlier rejection -> ROM lookup -> note lock

module tuner_engine(
    input  wire               clk,
    input  wire               rst,
    input  wire               enable,
    input  wire               sample_valid,
    input  wire signed [23:0] sample_in,

    output reg  [6:0]         midi_note,
    output reg  signed [6:0]  cents,
    output reg                note_valid
);

    // DC removal: dc += (x - dc) >> 8  (~30 Hz HPF)
    reg signed [23:0] dc_est;
    wire signed [23:0] sig = sample_in - dc_est;

    always @(posedge clk) begin
        if (rst || !enable)
            dc_est <= 24'sd0;
        else if (sample_valid)
            dc_est <= dc_est + ((sample_in - dc_est) >>> 8);
    end

    wire [22:0] abs_s = sig[23] ? (~sig[22:0] + 1) : sig[22:0];
    reg [22:0] peak;
    reg [17:0] decay_cnt;

    always @(posedge clk) begin
        if (rst || !enable) begin
            peak <= 0; decay_cnt <= 0;
        end else if (sample_valid) begin
            if (abs_s > peak) begin
                peak <= abs_s; decay_cnt <= 0;
            end else begin
                decay_cnt <= decay_cnt + 1;
                if (&decay_cnt && peak > 23'd50)
                    peak <= peak - (peak >> 5);
            end
        end
    end

    // Schmitt threshold = 25% of peak
    wire [22:0] thr = peak >> 2;
    wire sig_hi = (sig >  $signed({1'b0, thr}));
    wire sig_lo = (sig < -$signed({1'b0, thr}));

    reg        zc_state;
    reg [9:0]  pcnt;
    reg [9:0]  raw_period;
    reg        period_rdy;

    always @(posedge clk) begin
        if (rst || !enable) begin
            zc_state <= 0; pcnt <= 0; raw_period <= 0; period_rdy <= 0;
        end else if (sample_valid) begin
            period_rdy <= 0;
            pcnt <= pcnt + 1;
            case (zc_state)
                0: if (sig_lo) zc_state <= 1;
                1: if (sig_hi) begin
                    if (pcnt >= 10'd46 && pcnt <= 10'd588) begin
                        raw_period <= pcnt;
                        period_rdy <= 1;
                    end
                    pcnt <= 0; zc_state <= 0;
                end
            endcase
            if (pcnt >= 10'd620) begin pcnt <= 0; zc_state <= 0; end
        end
    end

    reg [9:0]  avg;
    reg        avg_valid;
    reg [14:0] timeout_cnt;

    wire [9:0] diff_abs = (raw_period > avg) ? (raw_period - avg) : (avg - raw_period);
    wire       accept   = !avg_valid || (diff_abs <= (avg >> 2));

    always @(posedge clk) begin
        if (rst || !enable) begin
            avg <= 0; avg_valid <= 0; timeout_cnt <= 0;
        end else begin
            // ~0.3s no-period timeout
            if (sample_valid) begin
                if (timeout_cnt < 15'd15000)
                    timeout_cnt <= timeout_cnt + 1;
                else begin
                    avg_valid   <= 0;
                    timeout_cnt <= 0;
                end
            end
            if (period_rdy) begin
                if (!avg_valid) begin
                    avg         <= raw_period;
                    avg_valid   <= 1;
                    timeout_cnt <= 0;
                end else if (accept) begin
                    if (raw_period > avg)
                        avg <= avg + ((raw_period - avg) >> 2);
                    else
                        avg <= avg - ((avg - raw_period) >> 2);
                    timeout_cnt <= 0;
                end
            end
        end
    end

    wire [9:0] rom_addr = avg - 10'd46;
    wire [6:0] rom_note;
    wire signed [6:0] rom_cents;

    tuner_rom u_rom (
        .period_addr(rom_addr), .midi_note(rom_note), .cents(rom_cents)
    );

    // Lock after 3 consecutive same notes
    reg [6:0] cand_note;
    reg [2:0] streak;
    reg [6:0] lock_note;
    reg       locked;

    wire alive = avg_valid && (peak > 23'd300);

    always @(posedge clk) begin
        if (rst || !enable) begin
            cand_note <= 0; streak <= 0;
            lock_note <= 0; locked <= 0;
            midi_note <= 0; cents <= 0; note_valid <= 0;
        end else begin
            if (period_rdy && accept && alive) begin
                if (rom_note == cand_note) begin
                    if (streak < 7) streak <= streak + 1;
                end else begin
                    cand_note <= rom_note;
                    streak    <= 1;
                end

                if (streak >= 3'd2 && rom_note == cand_note) begin
                    lock_note <= rom_note;
                    locked    <= 1;
                end

                if (locked) begin
                    midi_note  <= lock_note;
                    cents      <= rom_cents;
                    note_valid <= 1;
                end
            end

            if (peak < 23'd100) begin
                note_valid <= 0;
                locked     <= 0;
                streak     <= 0;
            end
        end
    end

endmodule
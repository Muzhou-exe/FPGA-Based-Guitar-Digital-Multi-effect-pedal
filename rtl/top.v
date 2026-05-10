`timescale 1ns / 1ps
// Audio chain: ADC -> Preamp -> IR -> LPF -> Delay -> Reverb -> Gain -> DAC
// sw[0]=bypass  sw[1]=tuner  sw[2]=delay  sw[3]=delay_mode  sw[4]=perf_mode

module top(
    input  wire        CLK100MHZ,
    input  wire        btnC, btnU, btnD, btnL, btnR,
    input  wire [15:0] sw,
    output wire [15:0] led,

    output wire tx_mclk, tx_lrck, tx_sclk, tx_data,
    output wire rx_mclk, rx_lrck, rx_sclk,
    input  wire rx_data,

    output wire oled_cs, oled_mosi, oled_sclk, oled_dc,
    output wire oled_res, oled_vccen, oled_pmoden,

    output wire [3:0] vga_r, vga_g, vga_b,
    output wire       vga_hs, vga_vs,
    inout  wire ps2_clk, ps2_data
);

    vga_ui u_vga (
        .clk(CLK100MHZ), .rst(rst),
        .preamp_mode(preamp_mode), .ir_enable(ir_enable),
        .reverb_enable(reverb_enable), .delay_enable(delay_enable),
        .bypass(bypass), .volume_level(volume_level), .delay_ms(delay_ms),
        .clk_audio(clk_audio), .sample_valid(sample_valid),
        .audio_sample(dac_sample),
        .vga_r(vga_r), .vga_g(vga_g), .vga_b(vga_b),
        .vga_hs(vga_hs), .vga_vs(vga_vs)
    );

    wire clk_audio;
    clk_wiz_0 u_clk_wiz (.clk_out1(clk_audio), .clk_in1(CLK100MHZ));

    reg [19:0] rst_cnt = 20'd0;
    wire rst = ~rst_cnt[19];
    always @(posedge CLK100MHZ)
        if (!rst_cnt[19]) rst_cnt <= rst_cnt + 20'd1;

    wire bypass       = sw[0];
    wire tuner_enable = sw[1];
    wire delay_enable = sw[2];
    wire delay_mode   = sw[3];   // 0=manual, 1=tap
    wire perf_mode    = sw[4];   // 1=performance, 0=edit

    wire [2:0] focused_module;
    wire [1:0] preamp_mode;
    wire       ir_enable, reverb_enable, mode_edit;
    wire [2:0] volume_level;
    wire [9:0] delay_ms;

    button_ctrl u_btn (
        .clk(CLK100MHZ), .rst(rst),
        .btnC(btnC), .btnU(btnU), .btnD(btnD), .btnL(btnL), .btnR(btnR),
        .perf_mode(perf_mode), .delay_mode(delay_mode),
        .mode_edit(mode_edit), .focused_module(focused_module),
        .preamp_mode(preamp_mode), .ir_enable(ir_enable),
        .reverb_enable(reverb_enable), .volume_level(volume_level),
        .delay_ms(delay_ms)
    );

    // delay_time (samples) = delay_ms * 48
    wire [14:0] delay_time = {delay_ms, 5'b0} + {1'b0, delay_ms, 4'b0};

    // CDC: CLK100MHZ -> clk_audio
    wire        bypass_a, ir_enable_a, reverb_enable_a, delay_enable_a;
    wire [1:0]  preamp_mode_a;
    wire [2:0]  volume_level_a;
    wire [14:0] delay_time_a;

    sync_bits #(.WIDTH(1))  s_byp (.clk(clk_audio),.rst(rst),.din(bypass),       .dout(bypass_a));
    sync_bits #(.WIDTH(1))  s_ir  (.clk(clk_audio),.rst(rst),.din(ir_enable),    .dout(ir_enable_a));
    sync_bits #(.WIDTH(1))  s_rvb (.clk(clk_audio),.rst(rst),.din(reverb_enable),.dout(reverb_enable_a));
    sync_bits #(.WIDTH(2))  s_pm  (.clk(clk_audio),.rst(rst),.din(preamp_mode),  .dout(preamp_mode_a));
    sync_bits #(.WIDTH(3))  s_vol (.clk(clk_audio),.rst(rst),.din(volume_level), .dout(volume_level_a));
    sync_bits #(.WIDTH(1))  s_dly (.clk(clk_audio),.rst(rst),.din(delay_enable), .dout(delay_enable_a));
    sync_bits #(.WIDTH(15)) s_dlt (.clk(clk_audio),.rst(rst),.din(delay_time),   .dout(delay_time_a));

    wire bclk, lrck;
    i2s_clk_gen u_i2s_clk (.clk_audio(clk_audio),.rst(rst),.bclk(bclk),.lrck(lrck));

    assign tx_mclk=clk_audio; assign rx_mclk=clk_audio;
    assign tx_sclk=bclk; assign rx_sclk=bclk;
    assign tx_lrck=lrck; assign rx_lrck=lrck;

    wire signed [23:0] adc_left, adc_right;
    wire sample_valid;
    i2s_rx u_rx (.clk_audio(clk_audio),.rst(rst),.bclk(bclk),.lrck(lrck),
        .sdin(rx_data),.left_sample(adc_left),.right_sample(adc_right),
        .sample_valid(sample_valid));

    reg signed [23:0] adc_reg, preamp_reg, gain_reg;

    wire signed [23:0] preamp_out;
    preamp_engine u_preamp (.clk(clk_audio),.rst(rst),.sample_valid(sample_valid),
        .fx_enable(1'b1),.preamp_mode(preamp_mode_a),
        .sample_in(adc_reg),.sample_out(preamp_out));

    wire signed [23:0] ir_out; wire ir_done;
    ir_engine u_ir (.clk(clk_audio),.rst(rst),.sample_valid(sample_valid),
        .sample_in(preamp_reg),.sample_out(ir_out),.done(ir_done));

    reg signed [23:0] ir_out_reg;
    always @(posedge clk_audio or posedge rst)
        if (rst) ir_out_reg<=24'sd0; else if (ir_done) ir_out_reg<=ir_out;
    wire signed [23:0] post_ir = ir_enable_a ? ir_out_reg : preamp_reg;

    wire signed [23:0] post_lpf;
    lpf_biquad u_lpf (.clk(clk_audio),.rst(rst),.sample_valid(sample_valid),
        .sample_in(post_ir),.sample_out(post_lpf));

    wire signed [23:0] post_delay;
    delay_engine u_delay (.clk(clk_audio),.rst(rst),.sample_valid(sample_valid),
        .sample_in(post_lpf),.delay_time(delay_time_a),
        .enable(delay_enable_a),.sample_out(post_delay));

    wire signed [23:0] reverb_out;
    reverb_engine u_reverb (.clk(clk_audio),.rst(rst),.sample_valid(sample_valid),
        .sample_in(post_delay),
        .mix_level(reverb_enable_a ? 4'd8 : 4'd0),.sample_out(reverb_out));

    wire signed [23:0] gain_out;
    output_gain u_gain (.sample_in(reverb_out),.volume_level(volume_level_a),
        .sample_out(gain_out));

    always @(posedge clk_audio or posedge rst) begin
        if (rst) begin adc_reg<=0; preamp_reg<=0; gain_reg<=0; end
        else if (sample_valid) begin
            adc_reg<=adc_left; preamp_reg<=preamp_out; gain_reg<=gain_out;
        end
    end

    wire signed [23:0] dac_sample = bypass_a ? adc_reg : gain_reg;
    i2s_tx u_tx (.clk_audio(clk_audio),.rst(rst),.bclk(bclk),.lrck(lrck),
        .left_sample(dac_sample),.right_sample(dac_sample),.sdout(tx_data));

    wire [6:0] midi_note; wire signed [6:0] tuner_cents; wire note_valid;
    tuner_engine u_tuner (.clk(clk_audio),.rst(rst),.enable(tuner_enable),
        .sample_valid(sample_valid),.sample_in(adc_left),
        .midi_note(midi_note),.cents(tuner_cents),.note_valid(note_valid));

    oled_ui u_oled_ui (
        .clk(CLK100MHZ), .rst(rst),
        .perf_mode(perf_mode), .mode_edit(mode_edit), .bypass(bypass),
        .tuner_enable(tuner_enable),
        .delay_enable(delay_enable), .delay_mode(delay_mode), .delay_ms(delay_ms),
        .focused_module(focused_module),
        .preamp_mode(preamp_mode), .ir_enable(ir_enable),
        .reverb_enable(reverb_enable), .volume_level(volume_level),
        .midi_note(midi_note), .tuner_cents(tuner_cents), .note_valid(note_valid),
        .oled_cs(oled_cs), .oled_mosi(oled_mosi), .oled_sclk_o(oled_sclk),
        .oled_dc(oled_dc), .oled_res(oled_res),
        .oled_vccen(oled_vccen), .oled_pmoden(oled_pmoden)
    );

    assign led[0]  = ~bypass;
    assign led[1]  = ir_enable;
    assign led[2]  = reverb_enable;
    assign led[3]  = delay_enable;
    assign led[4]  = perf_mode;
    assign led[5]  = (preamp_mode == 2'b01);
    assign led[6]  = (preamp_mode == 2'b10);
    assign led[7]  = (preamp_mode == 2'b11);
    assign led[8]  = (volume_level >= 3'd2);
    assign led[9]  = (volume_level >= 3'd4);
    assign led[10] = tuner_enable;
    assign led[11] = note_valid;
    assign led[12] = delay_mode;
    assign led[15:13] = 3'd0;

endmodule

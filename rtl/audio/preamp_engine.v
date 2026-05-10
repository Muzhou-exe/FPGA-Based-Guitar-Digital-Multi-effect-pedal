`timescale 1ns / 1ps
// HPF -> gain -> tanh(4x OS) -> LPF
// tanh LUT: k=2, THRESH=2^23 (full scale), 256 entries

module preamp_engine(
    input  wire               clk,
    input  wire               rst,
    input  wire               sample_valid,
    input  wire               fx_enable,
    input  wire [1:0]         preamp_mode,
    input  wire signed [23:0] sample_in,
    output reg  signed [23:0] sample_out
);

    reg [23:0] tanh_lut [0:255];
    initial begin
        tanh_lut[0] = 24'h000000; tanh_lut[1] = 24'h01098C;
        tanh_lut[2] = 24'h021310; tanh_lut[3] = 24'h031C83;
        tanh_lut[4] = 24'h0425DD; tanh_lut[5] = 24'h052F17;
        tanh_lut[6] = 24'h063826; tanh_lut[7] = 24'h074104;
        tanh_lut[8] = 24'h0849A9; tanh_lut[9] = 24'h09520B;
        tanh_lut[10] = 24'h0A5A23; tanh_lut[11] = 24'h0B61E9;
        tanh_lut[12] = 24'h0C6954; tanh_lut[13] = 24'h0D705D;
        tanh_lut[14] = 24'h0E76FB; tanh_lut[15] = 24'h0F7D27;
        tanh_lut[16] = 24'h1082D9; tanh_lut[17] = 24'h118809;
        tanh_lut[18] = 24'h128CAF; tanh_lut[19] = 24'h1390C4;
        tanh_lut[20] = 24'h14943F; tanh_lut[21] = 24'h15971A;
        tanh_lut[22] = 24'h16994D; tanh_lut[23] = 24'h179AD0;
        tanh_lut[24] = 24'h189B9C; tanh_lut[25] = 24'h199BAA;
        tanh_lut[26] = 24'h1A9AF3; tanh_lut[27] = 24'h1B9970;
        tanh_lut[28] = 24'h1C9719; tanh_lut[29] = 24'h1D93E9;
        tanh_lut[30] = 24'h1E8FD7; tanh_lut[31] = 24'h1F8ADE;
        tanh_lut[32] = 24'h2084F7; tanh_lut[33] = 24'h217E1B;
        tanh_lut[34] = 24'h227644; tanh_lut[35] = 24'h236D6D;
        tanh_lut[36] = 24'h24638E; tanh_lut[37] = 24'h2558A1;
        tanh_lut[38] = 24'h264CA2; tanh_lut[39] = 24'h273F8A;
        tanh_lut[40] = 24'h283153; tanh_lut[41] = 24'h2921F8;
        tanh_lut[42] = 24'h2A1174; tanh_lut[43] = 24'h2AFFC1;
        tanh_lut[44] = 24'h2BECDA; tanh_lut[45] = 24'h2CD8BA;
        tanh_lut[46] = 24'h2DC35C; tanh_lut[47] = 24'h2EACBC;
        tanh_lut[48] = 24'h2F94D4; tanh_lut[49] = 24'h307BA1;
        tanh_lut[50] = 24'h31611D; tanh_lut[51] = 24'h324546;
        tanh_lut[52] = 24'h332815; tanh_lut[53] = 24'h340988;
        tanh_lut[54] = 24'h34E99B; tanh_lut[55] = 24'h35C84A;
        tanh_lut[56] = 24'h36A591; tanh_lut[57] = 24'h37816D;
        tanh_lut[58] = 24'h385BDA; tanh_lut[59] = 24'h3934D6;
        tanh_lut[60] = 24'h3A0C5E; tanh_lut[61] = 24'h3AE26D;
        tanh_lut[62] = 24'h3BB702; tanh_lut[63] = 24'h3C8A1A;
        tanh_lut[64] = 24'h3D5BB3; tanh_lut[65] = 24'h3E2BC9;
        tanh_lut[66] = 24'h3EFA5C; tanh_lut[67] = 24'h3FC767;
        tanh_lut[68] = 24'h4092EA; tanh_lut[69] = 24'h415CE3;
        tanh_lut[70] = 24'h422550; tanh_lut[71] = 24'h42EC2F;
        tanh_lut[72] = 24'h43B17E; tanh_lut[73] = 24'h44753D;
        tanh_lut[74] = 24'h453769; tanh_lut[75] = 24'h45F803;
        tanh_lut[76] = 24'h46B708; tanh_lut[77] = 24'h477477;
        tanh_lut[78] = 24'h483051; tanh_lut[79] = 24'h48EA94;
        tanh_lut[80] = 24'h49A340; tanh_lut[81] = 24'h4A5A53;
        tanh_lut[82] = 24'h4B0FCF; tanh_lut[83] = 24'h4BC3B1;
        tanh_lut[84] = 24'h4C75FB; tanh_lut[85] = 24'h4D26AD;
        tanh_lut[86] = 24'h4DD5C5; tanh_lut[87] = 24'h4E8345;
        tanh_lut[88] = 24'h4F2F2C; tanh_lut[89] = 24'h4FD97B;
        tanh_lut[90] = 24'h508232; tanh_lut[91] = 24'h512952;
        tanh_lut[92] = 24'h51CEDC; tanh_lut[93] = 24'h5272CF;
        tanh_lut[94] = 24'h53152D; tanh_lut[95] = 24'h53B5F7;
        tanh_lut[96] = 24'h54552D; tanh_lut[97] = 24'h54F2D1;
        tanh_lut[98] = 24'h558EE3; tanh_lut[99] = 24'h562965;
        tanh_lut[100] = 24'h56C258; tanh_lut[101] = 24'h5759BD;
        tanh_lut[102] = 24'h57EF96; tanh_lut[103] = 24'h5883E4;
        tanh_lut[104] = 24'h5916A9; tanh_lut[105] = 24'h59A7E6;
        tanh_lut[106] = 24'h5A379C; tanh_lut[107] = 24'h5AC5CE;
        tanh_lut[108] = 24'h5B527E; tanh_lut[109] = 24'h5BDDAC;
        tanh_lut[110] = 24'h5C675B; tanh_lut[111] = 24'h5CEF8D;
        tanh_lut[112] = 24'h5D7644; tanh_lut[113] = 24'h5DFB81;
        tanh_lut[114] = 24'h5E7F48; tanh_lut[115] = 24'h5F0199;
        tanh_lut[116] = 24'h5F8277; tanh_lut[117] = 24'h6001E5;
        tanh_lut[118] = 24'h607FE4; tanh_lut[119] = 24'h60FC77;
        tanh_lut[120] = 24'h6177A0; tanh_lut[121] = 24'h61F162;
        tanh_lut[122] = 24'h6269BE; tanh_lut[123] = 24'h62E0B8;
        tanh_lut[124] = 24'h635651; tanh_lut[125] = 24'h63CA8C;
        tanh_lut[126] = 24'h643D6C; tanh_lut[127] = 24'h64AEF3;
        tanh_lut[128] = 24'h651F24; tanh_lut[129] = 24'h658E01;
        tanh_lut[130] = 24'h65FB8D; tanh_lut[131] = 24'h6667CA;
        tanh_lut[132] = 24'h66D2BC; tanh_lut[133] = 24'h673C64;
        tanh_lut[134] = 24'h67A4C5; tanh_lut[135] = 24'h680BE3;
        tanh_lut[136] = 24'h6871BF; tanh_lut[137] = 24'h68D65D;
        tanh_lut[138] = 24'h6939BF; tanh_lut[139] = 24'h699BE8;
        tanh_lut[140] = 24'h69FCDA; tanh_lut[141] = 24'h6A5C99;
        tanh_lut[142] = 24'h6ABB27; tanh_lut[143] = 24'h6B1887;
        tanh_lut[144] = 24'h6B74BC; tanh_lut[145] = 24'h6BCFC8;
        tanh_lut[146] = 24'h6C29AE; tanh_lut[147] = 24'h6C8271;
        tanh_lut[148] = 24'h6CDA13; tanh_lut[149] = 24'h6D3099;
        tanh_lut[150] = 24'h6D8603; tanh_lut[151] = 24'h6DDA55;
        tanh_lut[152] = 24'h6E2D92; tanh_lut[153] = 24'h6E7FBD;
        tanh_lut[154] = 24'h6ED0D8; tanh_lut[155] = 24'h6F20E6;
        tanh_lut[156] = 24'h6F6FE9; tanh_lut[157] = 24'h6FBDE5;
        tanh_lut[158] = 24'h700ADC; tanh_lut[159] = 24'h7056D2;
        tanh_lut[160] = 24'h70A1C7; tanh_lut[161] = 24'h70EBC1;
        tanh_lut[162] = 24'h7134C0; tanh_lut[163] = 24'h717CC8;
        tanh_lut[164] = 24'h71C3DB; tanh_lut[165] = 24'h7209FC;
        tanh_lut[166] = 24'h724F2E; tanh_lut[167] = 24'h729373;
        tanh_lut[168] = 24'h72D6CE; tanh_lut[169] = 24'h731942;
        tanh_lut[170] = 24'h735AD1; tanh_lut[171] = 24'h739B7E;
        tanh_lut[172] = 24'h73DB4A; tanh_lut[173] = 24'h741A3A;
        tanh_lut[174] = 24'h74584F; tanh_lut[175] = 24'h74958C;
        tanh_lut[176] = 24'h74D1F3; tanh_lut[177] = 24'h750D88;
        tanh_lut[178] = 24'h75484B; tanh_lut[179] = 24'h758240;
        tanh_lut[180] = 24'h75BB6A; tanh_lut[181] = 24'h75F3CA;
        tanh_lut[182] = 24'h762B64; tanh_lut[183] = 24'h766238;
        tanh_lut[184] = 24'h76984B; tanh_lut[185] = 24'h76CD9E;
        tanh_lut[186] = 24'h770233; tanh_lut[187] = 24'h77360D;
        tanh_lut[188] = 24'h77692E; tanh_lut[189] = 24'h779B98;
        tanh_lut[190] = 24'h77CD4E; tanh_lut[191] = 24'h77FE52;
        tanh_lut[192] = 24'h782EA6; tanh_lut[193] = 24'h785E4C;
        tanh_lut[194] = 24'h788D47; tanh_lut[195] = 24'h78BB98;
        tanh_lut[196] = 24'h78E942; tanh_lut[197] = 24'h791647;
        tanh_lut[198] = 24'h7942A9; tanh_lut[199] = 24'h796E69;
        tanh_lut[200] = 24'h79998B; tanh_lut[201] = 24'h79C410;
        tanh_lut[202] = 24'h79EDFA; tanh_lut[203] = 24'h7A174B;
        tanh_lut[204] = 24'h7A4006; tanh_lut[205] = 24'h7A682B;
        tanh_lut[206] = 24'h7A8FBE; tanh_lut[207] = 24'h7AB6BF;
        tanh_lut[208] = 24'h7ADD31; tanh_lut[209] = 24'h7B0316;
        tanh_lut[210] = 24'h7B2870; tanh_lut[211] = 24'h7B4D40;
        tanh_lut[212] = 24'h7B7188; tanh_lut[213] = 24'h7B954A;
        tanh_lut[214] = 24'h7BB888; tanh_lut[215] = 24'h7BDB44;
        tanh_lut[216] = 24'h7BFD7F; tanh_lut[217] = 24'h7C1F3B;
        tanh_lut[218] = 24'h7C407A; tanh_lut[219] = 24'h7C613D;
        tanh_lut[220] = 24'h7C8187; tanh_lut[221] = 24'h7CA158;
        tanh_lut[222] = 24'h7CC0B2; tanh_lut[223] = 24'h7CDF98;
        tanh_lut[224] = 24'h7CFE0A; tanh_lut[225] = 24'h7D1C0B;
        tanh_lut[226] = 24'h7D399B; tanh_lut[227] = 24'h7D56BD;
        tanh_lut[228] = 24'h7D7371; tanh_lut[229] = 24'h7D8FBA;
        tanh_lut[230] = 24'h7DAB98; tanh_lut[231] = 24'h7DC70E;
        tanh_lut[232] = 24'h7DE21C; tanh_lut[233] = 24'h7DFCC5;
        tanh_lut[234] = 24'h7E1709; tanh_lut[235] = 24'h7E30EA;
        tanh_lut[236] = 24'h7E4A69; tanh_lut[237] = 24'h7E6388;
        tanh_lut[238] = 24'h7E7C49; tanh_lut[239] = 24'h7E94AB;
        tanh_lut[240] = 24'h7EACB2; tanh_lut[241] = 24'h7EC45D;
        tanh_lut[242] = 24'h7EDBAE; tanh_lut[243] = 24'h7EF2A8;
        tanh_lut[244] = 24'h7F0949; tanh_lut[245] = 24'h7F1F95;
        tanh_lut[246] = 24'h7F358D; tanh_lut[247] = 24'h7F4B30;
        tanh_lut[248] = 24'h7F6081; tanh_lut[249] = 24'h7F7582;
        tanh_lut[250] = 24'h7F8A32; tanh_lut[251] = 24'h7F9E93;
        tanh_lut[252] = 24'h7FB2A6; tanh_lut[253] = 24'h7FC66D;
        tanh_lut[254] = 24'h7FD9E8; tanh_lut[255] = 24'h7FED19;
    end

    localparam signed [17:0] HPF_B0 =  18'sd129797;
    localparam signed [17:0] HPF_B1 = -18'sd129797;
    localparam signed [17:0] HPF_P  =  18'sd128524;

    localparam signed [17:0] LPF_B0_GL = 18'sd33217;   // 5kHz
    localparam signed [17:0] LPF_P_GL  = 18'sd64637;
    localparam signed [17:0] LPF_B0_OD = 18'sd24789;   // 3.5kHz
    localparam signed [17:0] LPF_P_OD  = 18'sd81506;
    localparam signed [17:0] LPF_B0_LD = 18'sd27706;   // 4kHz
    localparam signed [17:0] LPF_P_LD  = 18'sd75677;

    localparam signed [39:0] THRESH = 40'sd8388608;  // 2^23

    reg signed [23:0] hpf_xp, hpf_yp;
    reg signed [23:0] lpf_xp, lpf_yp;
    reg signed [23:0] prev_hpf;

    wire signed [41:0] hpf_p1 = sample_in * HPF_B0;
    wire signed [41:0] hpf_p2 = hpf_xp    * HPF_B1;
    wire signed [41:0] hpf_p3 = hpf_yp    * HPF_P;
    wire signed [47:0] hpf_acc = {{6{hpf_p1[41]}}, hpf_p1}
                                + {{6{hpf_p2[41]}}, hpf_p2}
                                + {{6{hpf_p3[41]}}, hpf_p3};
    wire hpf_ovf = (hpf_acc[47:40] != {8{hpf_acc[40]}});
    wire signed [23:0] hpf_out = hpf_ovf ?
        (hpf_acc[47] ? 24'sh800000 : 24'sh7FFFFF) : hpf_acc[40:17];

    // 4x oversample: linear interp between prev_hpf and hpf_out at t=0.25/0.5/0.75/1.0
    wire signed [24:0] os_mid_sum = {hpf_out[23], hpf_out} + {prev_hpf[23], prev_hpf};
    wire signed [23:0] os_q2 = os_mid_sum[24:1];

    wire signed [24:0] os_q1_sum = {prev_hpf[23], prev_hpf} + {os_q2[23], os_q2};
    wire signed [23:0] os_q1 = os_q1_sum[24:1];

    wire signed [24:0] os_q3_sum = {hpf_out[23], hpf_out} + {os_q2[23], os_q2};
    wire signed [23:0] os_q3 = os_q3_sum[24:1];

    reg signed [39:0] gain_a, gain_b, gain_c, gain_d;

    reg [22:0] abs_a, abs_b, abs_c, abs_d;
    reg  [7:0] idx_a, idx_b, idx_c, idx_d;
    reg [14:0] frac_a, frac_b, frac_c, frac_d;
    reg [23:0] lo_a, hi_a, lo_b, hi_b, lo_c, hi_c, lo_d, hi_d;
    reg signed [24:0] dif_a, dif_b, dif_c, dif_d;
    reg signed [39:0] iprod_a, iprod_b, iprod_c, iprod_d;
    reg [23:0] ival_a, ival_b, ival_c, ival_d;
    reg signed [31:0] clip_a, clip_b, clip_c, clip_d;

    reg signed [17:0] lpf_b0_sel, lpf_p_sel;
    reg signed [31:0] clip_out;
    reg signed [23:0] lpf_x_cur;
    reg signed [41:0] lpf_m1, lpf_m2, lpf_m3;
    reg signed [47:0] lpf_acc_r;
    reg signed [23:0] lpf_out_r;

    // 40-bit signed for <<<7 without overflow
    wire signed [39:0] hpf_ext = {{16{hpf_out[23]}}, hpf_out};
    wire signed [39:0] q3_ext  = {{16{os_q3[23]}}, os_q3};
    wire signed [39:0] q2_ext  = {{16{os_q2[23]}}, os_q2};
    wire signed [39:0] q1_ext  = {{16{os_q1[23]}}, os_q1};

    always @(*) begin
        gain_a = 40'sd0; gain_b = 40'sd0; gain_c = 40'sd0; gain_d = 40'sd0;
        abs_a = 23'd0; abs_b = 23'd0; abs_c = 23'd0; abs_d = 23'd0;
        idx_a = 8'd0; idx_b = 8'd0; idx_c = 8'd0; idx_d = 8'd0;
        frac_a = 15'd0; frac_b = 15'd0; frac_c = 15'd0; frac_d = 15'd0;
        lo_a = 24'd0; hi_a = 24'd0; lo_b = 24'd0; hi_b = 24'd0;
        lo_c = 24'd0; hi_c = 24'd0; lo_d = 24'd0; hi_d = 24'd0;
        dif_a = 25'sd0; dif_b = 25'sd0; dif_c = 25'sd0; dif_d = 25'sd0;
        iprod_a = 40'sd0; iprod_b = 40'sd0; iprod_c = 40'sd0; iprod_d = 40'sd0;
        ival_a = 24'd0; ival_b = 24'd0; ival_c = 24'd0; ival_d = 24'd0;
        clip_a = 32'sd0; clip_b = 32'sd0; clip_c = 32'sd0; clip_d = 32'sd0;
        clip_out    = 32'sd0;
        lpf_b0_sel  = LPF_B0_GL;
        lpf_p_sel   = LPF_P_GL;
        lpf_x_cur   = 24'sd0;
        lpf_m1 = 42'sd0; lpf_m2 = 42'sd0; lpf_m3 = 42'sd0;
        lpf_acc_r   = 48'sd0;
        lpf_out_r   = 24'sd0;

        case (preamp_mode)
            2'b01:   begin lpf_b0_sel = LPF_B0_GL; lpf_p_sel = LPF_P_GL; end
            2'b10:   begin lpf_b0_sel = LPF_B0_OD; lpf_p_sel = LPF_P_OD; end
            2'b11:   begin lpf_b0_sel = LPF_B0_LD; lpf_p_sel = LPF_P_LD; end
            default: begin lpf_b0_sel = LPF_B0_GL; lpf_p_sel = LPF_P_GL; end
        endcase

        case (preamp_mode)
            2'b01: begin // Glass: 16x
                gain_a = hpf_ext <<< 4;
                gain_b = q3_ext  <<< 4;
                gain_c = q2_ext  <<< 4;
                gain_d = q1_ext  <<< 4;
            end
            2'b10: begin // OD: 64x
                gain_a = hpf_ext <<< 6;
                gain_b = q3_ext  <<< 6;
                gain_c = q2_ext  <<< 6;
                gain_d = q1_ext  <<< 6;
            end
            2'b11: begin // Lead: 128x
                gain_a = hpf_ext <<< 7;
                gain_b = q3_ext  <<< 7;
                gain_c = q2_ext  <<< 7;
                gain_d = q1_ext  <<< 7;
            end
            default: begin
                gain_a = hpf_ext;
                gain_b = q3_ext;
                gain_c = q2_ext;
                gain_d = q1_ext;
            end
        endcase

        // tanh lookup with linear interpolation, 4 parallel paths (a..d)
        if (gain_a[39])
            abs_a = ((-gain_a) >= THRESH) ? 23'd8388607 : (-gain_a);
        else
            abs_a = (gain_a >= THRESH) ? 23'd8388607 : gain_a[22:0];
        idx_a = abs_a[22:15]; frac_a = abs_a[14:0];
        lo_a = tanh_lut[idx_a];
        hi_a = tanh_lut[(idx_a == 8'd255) ? 8'd255 : (idx_a + 8'd1)];
        dif_a = {1'b0, hi_a} - {1'b0, lo_a};
        iprod_a = dif_a * $signed({1'b0, frac_a});
        ival_a = lo_a + iprod_a[38:15];
        clip_a = gain_a[39] ? -{{8{1'b0}}, ival_a} : {{8{1'b0}}, ival_a};

        if (gain_b[39])
            abs_b = ((-gain_b) >= THRESH) ? 23'd8388607 : (-gain_b);
        else
            abs_b = (gain_b >= THRESH) ? 23'd8388607 : gain_b[22:0];
        idx_b = abs_b[22:15]; frac_b = abs_b[14:0];
        lo_b = tanh_lut[idx_b];
        hi_b = tanh_lut[(idx_b == 8'd255) ? 8'd255 : (idx_b + 8'd1)];
        dif_b = {1'b0, hi_b} - {1'b0, lo_b};
        iprod_b = dif_b * $signed({1'b0, frac_b});
        ival_b = lo_b + iprod_b[38:15];
        clip_b = gain_b[39] ? -{{8{1'b0}}, ival_b} : {{8{1'b0}}, ival_b};

        if (gain_c[39])
            abs_c = ((-gain_c) >= THRESH) ? 23'd8388607 : (-gain_c);
        else
            abs_c = (gain_c >= THRESH) ? 23'd8388607 : gain_c[22:0];
        idx_c = abs_c[22:15]; frac_c = abs_c[14:0];
        lo_c = tanh_lut[idx_c];
        hi_c = tanh_lut[(idx_c == 8'd255) ? 8'd255 : (idx_c + 8'd1)];
        dif_c = {1'b0, hi_c} - {1'b0, lo_c};
        iprod_c = dif_c * $signed({1'b0, frac_c});
        ival_c = lo_c + iprod_c[38:15];
        clip_c = gain_c[39] ? -{{8{1'b0}}, ival_c} : {{8{1'b0}}, ival_c};

        if (gain_d[39])
            abs_d = ((-gain_d) >= THRESH) ? 23'd8388607 : (-gain_d);
        else
            abs_d = (gain_d >= THRESH) ? 23'd8388607 : gain_d[22:0];
        idx_d = abs_d[22:15]; frac_d = abs_d[14:0];
        lo_d = tanh_lut[idx_d];
        hi_d = tanh_lut[(idx_d == 8'd255) ? 8'd255 : (idx_d + 8'd1)];
        dif_d = {1'b0, hi_d} - {1'b0, lo_d};
        iprod_d = dif_d * $signed({1'b0, frac_d});
        ival_d = lo_d + iprod_d[38:15];
        clip_d = gain_d[39] ? -{{8{1'b0}}, ival_d} : {{8{1'b0}}, ival_d};

        // >>>2 = OS average (/4), >>>4 more = output atten (/16) -> ~6% FS output
        clip_out = ((clip_a + clip_b) + (clip_c + clip_d)) >>> 6;

        if (clip_out > 32'sd8388607)
            lpf_x_cur = 24'sh7FFFFF;
        else if (clip_out < -32'sd8388608)
            lpf_x_cur = 24'sh800000;
        else
            lpf_x_cur = clip_out[23:0];

        lpf_m1    = lpf_x_cur * lpf_b0_sel;
        lpf_m2    = lpf_xp    * lpf_b0_sel;
        lpf_m3    = lpf_yp    * lpf_p_sel;
        lpf_acc_r = {{6{lpf_m1[41]}}, lpf_m1}
                  + {{6{lpf_m2[41]}}, lpf_m2}
                  + {{6{lpf_m3[41]}}, lpf_m3};
        if (lpf_acc_r[47:40] != {8{lpf_acc_r[40]}})
            lpf_out_r = lpf_acc_r[47] ? 24'sh800000 : 24'sh7FFFFF;
        else
            lpf_out_r = lpf_acc_r[40:17];

        if (!fx_enable || preamp_mode == 2'b00)
            sample_out = sample_in;
        else
            sample_out = lpf_out_r;
    end

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            hpf_xp   <= 24'sd0;
            hpf_yp   <= 24'sd0;
            lpf_xp   <= 24'sd0;
            lpf_yp   <= 24'sd0;
            prev_hpf  <= 24'sd0;
        end else if (sample_valid) begin
            hpf_xp   <= sample_in;
            hpf_yp   <= hpf_out;
            prev_hpf  <= hpf_out;
            lpf_xp   <= lpf_x_cur;
            lpf_yp   <= lpf_out_r;
        end
    end

endmodule

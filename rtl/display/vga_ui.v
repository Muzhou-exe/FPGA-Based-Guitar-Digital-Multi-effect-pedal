`timescale 1ns / 1ps
// 640x480 VGA: signal-chain boxes (top), waveform (mid), status bar (bot)

module vga_ui(
    input  wire        clk,          // 100 MHz
    input  wire        rst,
    input  wire [1:0]  preamp_mode,
    input  wire        ir_enable, reverb_enable, delay_enable, bypass,
    input  wire [2:0]  volume_level,
    input  wire [9:0]  delay_ms,
    input  wire        clk_audio,
    input  wire        sample_valid,
    input  wire signed [23:0] audio_sample,
    output wire [3:0]  vga_r, vga_g, vga_b,
    output wire        vga_hs, vga_vs
);

    // 25 MHz pixel clock
    reg [1:0] clk_div = 0;
    always @(posedge clk) clk_div <= clk_div + 1;
    wire clk_vga; BUFG u_bufg_vga(.I(clk_div[1]),.O(clk_vga));

    wire [9:0] hc, vc; wire active;
    vga_timing u_vt(.clk25(clk_vga),.rst(rst),
        .h_cnt(hc),.v_cnt(vc),.active(active),.hsync(vga_hs),.vsync(vga_vs));

    // Waveform ring buffer, dual-clock BRAM
    (* ram_style = "block" *) reg [7:0] wf_buf [0:511];
    reg [8:0] wf_wr_ptr;

    always @(posedge clk_audio) begin
        if (rst) wf_wr_ptr <= 0;
        else if (sample_valid) begin
            wf_buf[wf_wr_ptr] <= audio_sample[23:16] ^ 8'h80;
            wf_wr_ptr <= wf_wr_ptr + 1;
        end
    end

    // CDC: write pointer -> VGA domain
    reg [8:0] wr_s1, wr_s2;
    always @(posedge clk_vga) begin wr_s1<=wf_wr_ptr; wr_s2<=wr_s1; end

    wire [8:0] wf_rd_addr = wr_s2 + hc[8:0] - 9'd64;
    reg [7:0] wf_sample;
    always @(posedge clk_vga) wf_sample <= wf_buf[wf_rd_addr];

    // 16x16 pixel-doubled font cells
    wire [5:0] tcol = hc[9:4];
    wire [4:0] trow = vc[8:4];
    wire [2:0] fx = hc[3:1], fy = vc[3:1];

    reg [6:0] vga_char; wire [7:0] vga_bmp;
    font_rom u_vfont(.char_code(vga_char),.row(fy),.bitmap(vga_bmp));
    wire char_on = vga_bmp[3'd7 - fx];

    reg [6:0] pm0,pm1,pm2,pm3,pm4;
    always @(*) case(preamp_mode)
        0:begin pm0="C";pm1="l";pm2="e";pm3="a";pm4="n";end
        1:begin pm0="G";pm1="l";pm2="a";pm3="s";pm4="s";end
        2:begin pm0="O";pm1="v";pm2="e";pm3="r";pm4="D";end
        3:begin pm0="L";pm1="e";pm2="a";pm3="d";pm4=" ";end
    endcase
    function [6:0] dig; input [3:0] v; dig=48+{3'd0,v}; endfunction
    wire [3:0] dh=delay_ms/100; wire [6:0] dr=delay_ms%100;
    wire [3:0] dt=dr/10, ddo=dr%10;

    // Signal chain boxes: 5 x 104px wide, 24px gaps, y=8..55
    localparam BY0=8, BY1=55;
    localparam B0=16,  B0E=119;    // PREAMP
    localparam B1=144, B1E=247;    // IR
    localparam B2=272, B2E=375;    // DELAY
    localparam B3=400, B3E=503;    // REVERB
    localparam B4=528, B4E=631;    // GAIN

    wire in_b0=(hc>=B0&&hc<=B0E&&vc>=BY0&&vc<=BY1);
    wire in_b1=(hc>=B1&&hc<=B1E&&vc>=BY0&&vc<=BY1);
    wire in_b2=(hc>=B2&&hc<=B2E&&vc>=BY0&&vc<=BY1);
    wire in_b3=(hc>=B3&&hc<=B3E&&vc>=BY0&&vc<=BY1);
    wire in_b4=(hc>=B4&&hc<=B4E&&vc>=BY0&&vc<=BY1);
    wire in_box = in_b0|in_b1|in_b2|in_b3|in_b4;

    wire on_bdr = in_box && (
        vc==BY0||vc==BY0+1||vc==BY1||vc==BY1-1||
        hc==B0||hc==B0+1||hc==B0E||hc==B0E-1||
        hc==B1||hc==B1+1||hc==B1E||hc==B1E-1||
        hc==B2||hc==B2+1||hc==B2E||hc==B2E-1||
        hc==B3||hc==B3+1||hc==B3E||hc==B3E-1||
        hc==B4||hc==B4+1||hc==B4E||hc==B4E-1);

    reg [11:0] bdr_col;
    always @(*) begin
        bdr_col=12'h555;
        if(in_b0) bdr_col=12'hFFF;
        if(in_b1) bdr_col=ir_enable?12'h0D0:12'hD00;
        if(in_b2) bdr_col=delay_enable?12'h0D0:12'hD00;
        if(in_b3) bdr_col=reverb_enable?12'h0D0:12'hD00;
        if(in_b4) bdr_col=12'hFFF;
    end

    // Waveform: y=72..431, active x=64..575 (512 samples)
    localparam WY0=72, WY1=431;
    localparam WCY=(WY0+WY1)/2;

    wire in_wf_area = (vc>=WY0 && vc<=WY1);
    wire in_wf_data = (hc>=64 && hc<=575 && in_wf_area);

    // wf_y = WCY - (sample - 128) * 1.375
    wire signed [9:0] s_offset = {2'b0, wf_sample} - 10'sd128;
    wire signed [9:0] s_scaled = s_offset + (s_offset >>> 2) + (s_offset >>> 3);
    wire [9:0] wf_y = WCY - s_scaled;

    wire wf_above = (wf_y <= WCY);
    wire wf_fill = in_wf_data && (
        (wf_above && vc >= wf_y && vc <= WCY) ||
        (!wf_above && vc >= WCY && vc <= wf_y));

    wire wf_edge = in_wf_data && (vc >= wf_y - 1 && vc <= wf_y + 1);
    wire wf_cline = in_wf_area && (vc==WCY || vc==WCY+1);

    wire wf_hgrid = in_wf_area && (
        vc==WY0+45 || vc==WY0+90 || vc==WY0+135 ||
        vc==WY1-45 || vc==WY1-90 || vc==WY1-135);
    wire wf_vgrid = in_wf_data && (
        hc==192 || hc==320 || hc==448);

    reg [11:0] text_fg;
    always @(*) begin
        vga_char=" "; text_fg=12'hAAA;

        case(trow)
        5'd1: begin text_fg=12'hFFF;
            case(tcol)
                1:vga_char="P";2:vga_char="R";3:vga_char="E";
                4:vga_char="A";5:vga_char="M";6:vga_char="P";
                9:vga_char="I";10:vga_char="R";
                8:begin vga_char=">";text_fg=12'h444;end
                15:begin vga_char=">";text_fg=12'h444;end
                23:begin vga_char=">";text_fg=12'h444;end
                31:begin vga_char=">";text_fg=12'h444;end
                17:vga_char="D";18:vga_char="E";19:vga_char="L";
                20:vga_char="A";21:vga_char="Y";
                25:vga_char="R";26:vga_char="E";27:vga_char="V";
                28:vga_char="E";29:vga_char="R";30:vga_char="B";
                33:vga_char="G";34:vga_char="A";35:vga_char="I";
                36:vga_char="N";
                default:;
            endcase end

        5'd2: begin
            case(tcol)
                2:begin vga_char=pm0;text_fg=12'h0E0;end
                3:begin vga_char=pm1;text_fg=12'h0E0;end
                4:begin vga_char=pm2;text_fg=12'h0E0;end
                5:begin vga_char=pm3;text_fg=12'h0E0;end
                6:begin vga_char=pm4;text_fg=12'h0E0;end
                9:begin vga_char=ir_enable?"O":"O";text_fg=ir_enable?12'h0C0:12'hC00;end
                10:begin vga_char=ir_enable?"N":"F";text_fg=ir_enable?12'h0C0:12'hC00;end
                11:begin vga_char=ir_enable?" ":"F";text_fg=ir_enable?12'h0C0:12'hC00;end
                17:begin vga_char=(dh>0)?dig(dh):" ";text_fg=delay_enable?12'h0CC:12'h800;end
                18:begin vga_char=(dh>0||dt>0)?dig(dt):" ";text_fg=delay_enable?12'h0CC:12'h800;end
                19:begin vga_char=dig(ddo);text_fg=delay_enable?12'h0CC:12'h800;end
                20:begin vga_char="m";text_fg=12'h666;end
                21:begin vga_char="s";text_fg=12'h666;end
                25:begin vga_char=reverb_enable?"O":"O";text_fg=reverb_enable?12'h0C0:12'hC00;end
                26:begin vga_char=reverb_enable?"N":"F";text_fg=reverb_enable?12'h0C0:12'hC00;end
                27:begin vga_char=reverb_enable?" ":"F";text_fg=reverb_enable?12'h0C0:12'hC00;end
                34:begin vga_char=dig({1'b0,volume_level});text_fg=12'h0E0;end
                35:begin vga_char="/";text_fg=12'h666;end
                36:begin vga_char="7";text_fg=12'h666;end
                default:;
            endcase end

        5'd28: begin text_fg=12'h444;
            case(tcol)
                1:vga_char="G";2:vga_char="U";3:vga_char="I";4:vga_char="T";
                5:vga_char="A";6:vga_char="R";8:vga_char="F";9:vga_char="X";
                11:vga_char="P";12:vga_char="E";13:vga_char="D";14:vga_char="A";15:vga_char="L";
                default:;
            endcase
            if(bypass) begin
                case(tcol) 33:begin vga_char="B";text_fg=12'hF00;end
                    34:begin vga_char="Y";text_fg=12'hF00;end
                    35:begin vga_char="P";text_fg=12'hF00;end
                    36:begin vga_char="A";text_fg=12'hF00;end
                    37:begin vga_char="S";text_fg=12'hF00;end
                    38:begin vga_char="S";text_fg=12'hF00;end
                endcase
            end
        end

        default:;
        endcase
    end

    // Pixel painter, priority order
    reg [11:0] pixel;
    always @(*) begin
        pixel = 12'h111;
        if (in_box && !on_bdr) pixel = 12'h222;
        if (on_bdr) pixel = bdr_col;
        if (in_wf_area) pixel = 12'h000;
        if (wf_hgrid || wf_vgrid) pixel = 12'h111;
        if (wf_cline) pixel = 12'h333;
        if (wf_fill) pixel = 12'h092;
        if (wf_edge) pixel = 12'h0F5;
        if (char_on && vga_char != " ") pixel = text_fg;
    end

    assign vga_r = active ? pixel[11:8] : 4'd0;
    assign vga_g = active ? pixel[7:4]  : 4'd0;
    assign vga_b = active ? pixel[3:0]  : 4'd0;

endmodule
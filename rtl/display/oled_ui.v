`timescale 1ns / 1ps
//
// oled_ui.v — SSD1331 OLED UI with Performance + Edit modes
//
// Pages: 0=Home  1-5=Edit(Pre/IR/Rev/Vol/Delay)  6=Tuner  7=Performance
// Priority: Tuner > Performance > Edit
//

module oled_ui(
    input  wire       clk, rst,
    input  wire       perf_mode, mode_edit, bypass, tuner_enable,
    input  wire       delay_enable, delay_mode,
    input  wire [9:0] delay_ms,
    input  wire [2:0] focused_module,
    input  wire [1:0] preamp_mode,
    input  wire       ir_enable, reverb_enable,
    input  wire [2:0] volume_level,
    input  wire [6:0] midi_note,
    input  wire signed [6:0] tuner_cents,
    input  wire       note_valid,
    output wire       oled_cs, oled_mosi, oled_sclk_o, oled_dc,
    output wire       oled_res, oled_vccen, oled_pmoden
);

    // ── Clock ──
    reg [4:0] clk_cnt=5'd0;
    always @(posedge clk) clk_cnt<=clk_cnt+5'd1;
    wire clk_oled; BUFG u_bufg_oled(.I(clk_cnt[4]),.O(clk_oled));

    // ── CDC ──
    reg pf_s1,pf_s2, me_s1,me_s2, bp_s1,bp_s2, te_s1,te_s2;
    reg de_s1,de_s2, dm_s1,dm_s2;
    reg [9:0] dms_s1,dms_s2;
    reg [2:0] fm_s1,fm_s2;
    reg [1:0] pm_s1,pm_s2;
    reg ir_s1,ir_s2, rv_s1,rv_s2;
    reg [2:0] vl_s1,vl_s2;
    reg [6:0] mn_s1,mn_s2, tc_s1,tc_s2;
    reg nv_s1,nv_s2;

    always @(posedge clk_oled or posedge rst) begin
        if (rst) begin
            pf_s1<=0;pf_s2<=0; me_s1<=0;me_s2<=0; bp_s1<=0;bp_s2<=0; te_s1<=0;te_s2<=0;
            de_s1<=0;de_s2<=0; dm_s1<=0;dm_s2<=0; dms_s1<=0;dms_s2<=0;
            fm_s1<=0;fm_s2<=0; pm_s1<=0;pm_s2<=0;
            ir_s1<=0;ir_s2<=0; rv_s1<=0;rv_s2<=0; vl_s1<=0;vl_s2<=0;
            mn_s1<=0;mn_s2<=0; tc_s1<=0;tc_s2<=0; nv_s1<=0;nv_s2<=0;
        end else begin
            pf_s1<=perf_mode;    pf_s2<=pf_s1;
            me_s1<=mode_edit;    me_s2<=me_s1;
            bp_s1<=bypass;       bp_s2<=bp_s1;
            te_s1<=tuner_enable; te_s2<=te_s1;
            de_s1<=delay_enable; de_s2<=de_s1;
            dm_s1<=delay_mode;   dm_s2<=dm_s1;
            dms_s1<=delay_ms;    dms_s2<=dms_s1;
            fm_s1<=focused_module; fm_s2<=fm_s1;
            pm_s1<=preamp_mode;  pm_s2<=pm_s1;
            ir_s1<=ir_enable;    ir_s2<=ir_s1;
            rv_s1<=reverb_enable;rv_s2<=rv_s1;
            vl_s1<=volume_level; vl_s2<=vl_s1;
            mn_s1<=midi_note;    mn_s2<=mn_s1;
            tc_s1<=tuner_cents;  tc_s2<=tc_s1;
            nv_s1<=note_valid;   nv_s2<=nv_s1;
        end
    end

    wire s_pf=pf_s2, s_me=me_s2, s_bp=bp_s2, s_te=te_s2;
    wire s_de=de_s2, s_dm=dm_s2; wire [9:0] s_dms=dms_s2;
    wire [2:0] s_fm=fm_s2; wire [1:0] s_pm=pm_s2;
    wire s_ir=ir_s2, s_rv=rv_s2; wire [2:0] s_vl=vl_s2;
    wire [6:0] s_mn=mn_s2; wire signed [6:0] s_tc=tc_s2; wire s_nv=nv_s2;

    // ── Display driver ──
    wire frame_begin, sending_pixels, sample_pixel;
    wire [12:0] pixel_index; reg [15:0] pixel_data;
    Oled_Display u_oled(.clk(clk_oled),.reset(rst),
        .frame_begin(frame_begin),.sending_pixels(sending_pixels),
        .sample_pixel(sample_pixel),.pixel_index(pixel_index),.pixel_data(pixel_data),
        .cs(oled_cs),.sdin(oled_mosi),.sclk(oled_sclk_o),
        .d_cn(oled_dc),.resn(oled_res),.vccen(oled_vccen),.pmoden(oled_pmoden));

    // ── Pixel position ──
    reg [6:0] px_x; reg [5:0] px_y;
    always @(posedge clk_oled or posedge rst) begin
        if (rst) begin px_x<=0;px_y<=0; end
        else if (frame_begin) begin px_x<=0;px_y<=0; end
        else if (sample_pixel) begin
            if (px_x==95) begin px_x<=0;px_y<=px_y+1; end else px_x<=px_x+1;
        end
    end
    wire [3:0] col=px_x[6:3]; wire [2:0] row=px_y[5:3];
    wire [2:0] sx=px_x[2:0], sy=px_y[2:0];

    // ── Font ──
    reg [6:0] font_char; wire [7:0] font_bmp;
    font_rom u_font(.char_code(font_char),.row(sy),.bitmap(font_bmp));
    wire font_px = font_bmp[3'd7-sx];

    // ── Helpers ──
    reg [6:0] pn0,pn1,pn2,pn3,pn4;
    always @(*) case(s_pm)
        0: begin pn0="C";pn1="l";pn2="e";pn3="a";pn4="n"; end
        1: begin pn0="G";pn1="l";pn2="a";pn3="s";pn4="s"; end
        2: begin pn0="O";pn1="v";pn2="e";pn3="r";pn4="D"; end
        3: begin pn0="L";pn1="e";pn2="a";pn3="d";pn4=" "; end
    endcase
    function [6:0] dig; input [3:0] v; dig=7'd48+{3'd0,v}; endfunction

    wire [3:0] dly_h=s_dms/100; wire [6:0] dly_r=s_dms%100;
    wire [3:0] dly_t=dly_r/10;  wire [3:0] dly_o=dly_r%10;

    wire [3:0] nc=s_mn%12;
    reg [6:0] nc0,nc1;
    always @(*) begin
        case(nc)
            0:begin nc0="C";nc1=" ";end 1:begin nc0="C";nc1="#";end
            2:begin nc0="D";nc1=" ";end 3:begin nc0="D";nc1="#";end
            4:begin nc0="E";nc1=" ";end 5:begin nc0="F";nc1=" ";end
            6:begin nc0="F";nc1="#";end 7:begin nc0="G";nc1=" ";end
            8:begin nc0="G";nc1="#";end 9:begin nc0="A";nc1=" ";end
            10:begin nc0="A";nc1="#";end 11:begin nc0="B";nc1=" ";end
            default:begin nc0="-";nc1=" ";end
        endcase
    end
    wire [6:0] abs_c=s_tc[6]?(-s_tc):s_tc;
    wire [6:0] csign=s_tc[6]?"-":"+";
    wire [3:0] ct=abs_c/10, co=abs_c%10;

    // ── Palette ──
    localparam BG=16'h0000, FG=16'h8410, GREEN=16'h07E0, DKGRN=16'h0320;
    localparam RED=16'hF800, YELLOW=16'hFE60, WHITE=16'hFFFF, CYAN=16'h07FF;
    localparam DIVCLR=16'h2104, BAR_ON=16'h2E65, BAR_OF=16'h1082;

    // ── Page select ──
    // Tuner overrides all, Performance overrides Edit
    wire [2:0] page = s_te ? 3'd6 :
                      s_pf ? 3'd7 :
                      s_me ? (s_fm + 3'd1) : 3'd0;

    // ── Rendering ──
    reg [15:0] fg, bg_c;

    always @(*) begin
        font_char=" "; fg=FG; bg_c=BG;

        case (page)

        // ════════════════════════════════════
        // PAGE 7: PERFORMANCE
        // ════════════════════════════════════
        3'd7: begin
            // Row 0: title
            if (row==0) begin
                if (s_bp) begin fg=RED;
                    case(col) 1:font_char="B";2:font_char="Y";3:font_char="P";
                        4:font_char="A";5:font_char="S";6:font_char="S"; default:; endcase
                end else begin fg=GREEN;
                    case(col) 0:font_char="G";1:font_char="U";2:font_char="I";
                        3:font_char="T";4:font_char="A";5:font_char="R";
                        7:font_char="F";8:font_char="X"; default:; endcase
                end
            end
            if (row==1) begin fg=DIVCLR; font_char="-"; end

            // Row 2: Pre:<mode>  ◄►
            if (row==2) begin
                case(col)
                    0:begin font_char="P";fg=WHITE;end 1:begin font_char="r";fg=WHITE;end
                    2:begin font_char="e";fg=WHITE;end 3:begin font_char=":";fg=WHITE;end
                    4:begin font_char=pn0;fg=GREEN;end 5:begin font_char=pn1;fg=GREEN;end
                    6:begin font_char=pn2;fg=GREEN;end 7:begin font_char=pn3;fg=GREEN;end
                    8:begin font_char=pn4;fg=GREEN;end
                   10:begin font_char="<";fg=DKGRN;end 11:begin font_char=">";fg=DKGRN;end
                    default:;
                endcase
            end

            // Row 3: IR:ON  Rv:ON
            if (row==3) begin
                case(col)
                    0:begin font_char="I";fg=FG;end 1:begin font_char="R";fg=FG;end
                    2:begin font_char=":";fg=FG;end
                    3:begin font_char=s_ir?"O":"O";fg=s_ir?GREEN:RED;end
                    4:begin font_char=s_ir?"N":"F";fg=s_ir?GREEN:RED;end
                    6:begin font_char="R";fg=FG;end 7:begin font_char="v";fg=FG;end
                    8:begin font_char=":";fg=FG;end
                    9:begin font_char=s_rv?"O":"O";fg=s_rv?GREEN:RED;end
                   10:begin font_char=s_rv?"N":"F";fg=s_rv?GREEN:RED;end
                    default:;
                endcase
            end

            // Row 4: Dl:ON XXXms
            if (row==4) begin
                case(col)
                    0:begin font_char="D";fg=FG;end 1:begin font_char="l";fg=FG;end
                    2:begin font_char=":";fg=FG;end
                    3:begin font_char=s_de?"O":"O";fg=s_de?GREEN:RED;end
                    4:begin font_char=s_de?"N":"F";fg=s_de?GREEN:RED;end
                    6:begin font_char=(dly_h>0)?dig(dly_h):" "; fg=CYAN;end
                    7:begin font_char=(dly_h>0||dly_t>0)?dig(dly_t):" "; fg=CYAN;end
                    8:begin font_char=dig(dly_o); fg=CYAN;end
                    9:begin font_char="m";fg=FG;end 10:begin font_char="s";fg=FG;end
                    default:;
                endcase
            end

            // Row 5: Vol bar + number
            if (row==5) begin
                if (col < 4'd7) begin
                    font_char=" ";
                    bg_c = ({1'b0,col}<{1'b0,s_vl}) ? BAR_ON : BAR_OF;
                end else begin
                    case(col)
                        7:begin font_char=" ";end
                        8:begin font_char=dig({1'b0,s_vl}); fg=GREEN;end
                        10:begin font_char="^";fg=DKGRN;end
                        11:begin font_char="v";fg=DKGRN;end
                        default:;
                    endcase
                end
            end

            if (row==6) begin fg=DIVCLR; font_char="-"; end

            // Row 7: C:tap   Perf
            if (row==7) begin fg=DKGRN;
                case(col) 0:font_char="C";1:font_char=":";
                    2:font_char="t";3:font_char="a";4:font_char="p";
                    8:font_char="P";9:font_char="e";10:font_char="r";11:font_char="f";
                    default:; endcase
            end
        end

        // ════════════════════════════════════
        // PAGE 0: HOME (edit mode overview)
        // ════════════════════════════════════
        3'd0: begin
            if (row==0) begin
                if (s_bp) begin fg=RED;
                    case(col) 1:font_char="B";2:font_char="Y";3:font_char="P";
                        4:font_char="A";5:font_char="S";6:font_char="S"; default:; endcase
                end else begin fg=GREEN;
                    case(col) 0:font_char="G";1:font_char="U";2:font_char="I";
                        3:font_char="T";4:font_char="A";5:font_char="R";
                        7:font_char="F";8:font_char="X"; default:; endcase
                end
            end
            if (row==1) begin fg=DIVCLR; font_char="-"; end
            if (row==2) begin
                case(col)
                    0:begin font_char="P";fg=WHITE;end 1:begin font_char="r";fg=WHITE;end
                    2:begin font_char="e";fg=WHITE;end 3:begin font_char=":";fg=WHITE;end
                    4:begin font_char=pn0;fg=GREEN;end 5:begin font_char=pn1;fg=GREEN;end
                    6:begin font_char=pn2;fg=GREEN;end 7:begin font_char=pn3;fg=GREEN;end
                    8:begin font_char=pn4;fg=GREEN;end default:;
                endcase
            end
            if (row==3) begin
                case(col)
                    0:begin font_char="I";fg=FG;end 1:begin font_char="R";fg=FG;end
                    2:begin font_char=":";fg=FG;end
                    3:begin font_char=s_ir?"O":"O";fg=s_ir?GREEN:RED;end
                    4:begin font_char=s_ir?"N":"F";fg=s_ir?GREEN:RED;end
                    6:begin font_char="R";fg=FG;end 7:begin font_char="v";fg=FG;end
                    8:begin font_char=":";fg=FG;end
                    9:begin font_char=s_rv?"O":"O";fg=s_rv?GREEN:RED;end
                   10:begin font_char=s_rv?"N":"F";fg=s_rv?GREEN:RED;end
                    default:;
                endcase
            end
            if (row==4) begin
                case(col)
                    0:begin font_char="D";fg=FG;end 1:begin font_char="l";fg=FG;end
                    2:begin font_char=":";fg=FG;end
                    3:begin font_char=s_de?"O":"O";fg=s_de?GREEN:RED;end
                    4:begin font_char=s_de?"N":"F";fg=s_de?GREEN:RED;end
                    6:begin font_char="V";fg=FG;end 7:begin font_char="o";fg=FG;end
                    8:begin font_char="l";fg=FG;end 9:begin font_char=":";fg=FG;end
                   10:begin font_char=dig({1'b0,s_vl});fg=GREEN;end
                    default:;
                endcase
            end
            if (row==5) begin fg=DIVCLR; font_char="-"; end
            if (row==6 && col<12) begin
                font_char=" "; bg_c=({1'b0,col}<{1'b0,s_vl})?BAR_ON:BAR_OF; end
            if (row==7) begin fg=DKGRN;
                case(col) 5:font_char="E";6:font_char="d";7:font_char="i";8:font_char="t"; default:; endcase end
        end

        // ── Edit pages 1-5 ──
        3'd1: begin // PREAMP
            if(row==0) begin fg=WHITE; case(col) 0:font_char="P";1:font_char="R";2:font_char="E";
                3:font_char="A";4:font_char="M";5:font_char="P"; default:; endcase end
            if(row==1) begin fg=DIVCLR;font_char="-";end
            if(row==2) begin fg=FG; case(col) 0:font_char="M";1:font_char="o";2:font_char="d";
                3:font_char="e";4:font_char=":"; default:; endcase end
            if(row==3) begin fg=GREEN; case(col) 1:font_char=">";3:font_char=pn0;4:font_char=pn1;
                5:font_char=pn2;6:font_char=pn3;7:font_char=pn4; default:; endcase end
            if(row==5) begin fg=DIVCLR;font_char="-";end
            if(row==6) begin fg=DKGRN; case(col) 0:font_char="U";1:font_char="/";2:font_char="D";
                3:font_char=":";4:font_char="m";5:font_char="o";6:font_char="d";7:font_char="e"; default:; endcase end
        end

        3'd2: begin // IR
            if(row==0) begin fg=WHITE; case(col) 0:font_char="I";1:font_char="R";3:font_char="C";
                4:font_char="A";5:font_char="B"; default:; endcase end
            if(row==1) begin fg=DIVCLR;font_char="-";end
            if(row==2) begin fg=FG; case(col) 0:font_char="S";1:font_char="t";2:font_char="a";
                3:font_char="t";4:font_char="u";5:font_char="s";6:font_char=":"; default:; endcase end
            if(row==3) begin fg=s_ir?GREEN:RED; case(col) 1:font_char=">";3:font_char=s_ir?"O":"O";
                4:font_char=s_ir?"N":"F";5:font_char=s_ir?" ":"F"; default:; endcase end
            if(row==5) begin fg=DIVCLR;font_char="-";end
            if(row==6) begin fg=DKGRN; case(col) 0:font_char="C";1:font_char=":";2:font_char="t";
                3:font_char="o";4:font_char="g";5:font_char="g";6:font_char="l";7:font_char="e"; default:; endcase end
        end

        3'd3: begin // REVERB
            if(row==0) begin fg=WHITE; case(col) 0:font_char="R";1:font_char="E";2:font_char="V";
                3:font_char="E";4:font_char="R";5:font_char="B"; default:; endcase end
            if(row==1) begin fg=DIVCLR;font_char="-";end
            if(row==2) begin fg=s_rv?GREEN:RED; case(col) 0:font_char=s_rv?"O":"O";
                1:font_char=s_rv?"N":"F";2:font_char=s_rv?" ":"F"; default:; endcase end
            if(row==5) begin fg=DIVCLR;font_char="-";end
            if(row==6) begin fg=DKGRN; case(col) 0:font_char="C";1:font_char=":";2:font_char="o";
                3:font_char="n";4:font_char="/";5:font_char="o";6:font_char="f";7:font_char="f"; default:; endcase end
        end

        3'd4: begin // VOLUME
            if(row==0) begin fg=WHITE; case(col) 0:font_char="V";1:font_char="O";2:font_char="L";
                3:font_char="U";4:font_char="M";5:font_char="E"; default:; endcase end
            if(row==1) begin fg=DIVCLR;font_char="-";end
            if(row==2) begin fg=FG; case(col) 0:font_char="L";1:font_char="e";2:font_char="v";
                3:font_char="e";4:font_char="l";5:font_char=":";
                7:begin font_char=dig({1'b0,s_vl});fg=GREEN;end 8:font_char="/";9:font_char="7"; default:; endcase end
            if(row==3 && col<12) begin font_char=" ";
                bg_c=({1'b0,col}<{1'b0,s_vl})?BAR_ON:BAR_OF; end
            if(row==5) begin fg=DIVCLR;font_char="-";end
            if(row==6) begin fg=DKGRN; case(col) 0:font_char="U";1:font_char="/";2:font_char="D";
                3:font_char=":";4:font_char="a";5:font_char="d";6:font_char="j"; default:; endcase end
        end

        3'd5: begin // DELAY
            if(row==0) begin fg=WHITE; case(col) 0:font_char="D";1:font_char="E";2:font_char="L";
                3:font_char="A";4:font_char="Y"; default:; endcase end
            if(row==1) begin fg=DIVCLR;font_char="-";end
            if(row==2) begin fg=FG;
                if(!s_dm) begin case(col) 0:font_char="M";1:font_char="a";2:font_char="n";
                    3:font_char="u";4:font_char="a";5:font_char="l"; default:; endcase
                end else begin case(col) 0:font_char="T";1:font_char="a";2:font_char="p";
                    4:font_char="T";5:font_char="e";6:font_char="m";7:font_char="p";8:font_char="o"; default:; endcase
                end
            end
            if(row==3) begin fg=GREEN;
                case(col) 2:font_char=(dly_h>0)?dig(dly_h):" ";
                    3:font_char=(dly_h>0||dly_t>0)?dig(dly_t):" ";
                    4:font_char=dig(dly_o); 5:begin font_char="m";fg=FG;end
                    6:begin font_char="s";fg=FG;end default:; endcase end
            if(row==4) begin
                case(col) 0:begin font_char="[";fg=FG;end
                    1:begin font_char=s_de?"O":"O";fg=s_de?GREEN:RED;end
                    2:begin font_char=s_de?"N":"F";fg=s_de?GREEN:RED;end
                    3:begin font_char=s_de?" ":"F";fg=s_de?GREEN:RED;end
                    4:begin font_char="]";fg=FG;end
                    6:begin font_char="s";fg=DKGRN;end 7:begin font_char="w";fg=DKGRN;end
                    8:begin font_char="2";fg=DKGRN;end default:; endcase end
            if(row==5) begin fg=DIVCLR;font_char="-";end
            if(row==6) begin fg=DKGRN;
                if(!s_dm) begin case(col) 0:font_char="U";1:font_char="/";2:font_char="D";
                    3:font_char=":";4:font_char="+";5:font_char="/";6:font_char="-";
                    7:font_char="1";8:font_char="0";9:font_char="m";10:font_char="s"; default:; endcase
                end else begin case(col) 0:font_char="U";1:font_char=":";
                    2:font_char="t";3:font_char="a";4:font_char="p";5:font_char="!"; default:; endcase
                end
            end
            if(row==7) begin fg=DKGRN; case(col) 0:font_char="s";1:font_char="w";2:font_char="3";
                3:font_char=":";4:font_char="m";5:font_char="o";6:font_char="d";7:font_char="e"; default:; endcase end
        end

        // ── TUNER ──
        3'd6: begin
            if(row==0) begin fg=YELLOW; case(col) 0:font_char="T";1:font_char="U";2:font_char="N";
                3:font_char="E";4:font_char="R"; default:; endcase end
            if(row==1) begin fg=DIVCLR;font_char="-";end
            if(row==2) begin
                if(s_nv) begin fg=(abs_c<7)?GREEN:YELLOW;
                    case(col) 5:font_char=nc0;6:font_char=nc1; default:; endcase
                end else begin fg=FG; case(col) 4:font_char="-";5:font_char="-"; default:; endcase end
            end
            if(row==3&&s_nv) begin fg=FG;
                case(col) 4:font_char=csign;5:font_char=(ct>0)?dig(ct):" ";
                    6:font_char=dig(co);7:font_char="c"; default:; endcase end
            if(row==4&&col<12) begin font_char=" ";
                if(col==5||col==6) bg_c=DIVCLR;
                if(s_nv) begin:cb reg[3:0]be; be=abs_c[5:2]; if(be>5)be=5;
                    if(s_tc[6]) begin if(col<5&&(5-col)<=be) bg_c=(abs_c<10)?GREEN:YELLOW; end
                    else begin if(col>6&&(col-6)<=be) bg_c=(abs_c<10)?GREEN:YELLOW; end
                end
            end
            if(row==5) begin fg=DIVCLR;font_char="-";end
            if(row==7) begin fg=DKGRN; case(col) 3:font_char="s";4:font_char="w";5:font_char="1";
                6:font_char=":";7:font_char="o";8:font_char="f";9:font_char="f"; default:; endcase end
        end

        default: ;
        endcase
    end

    always @(*) pixel_data = font_px ? fg : bg_c;

endmodule

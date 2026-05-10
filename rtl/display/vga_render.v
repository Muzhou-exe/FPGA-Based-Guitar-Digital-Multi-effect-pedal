`timescale 1ns / 1ps
//
// vga_render.v — VGA 640x480 GUI for guitar FX pedal
//
// Layout (80 cols x 60 rows, 8x8 font):
//   Rows  0- 3: Top bar (mode, bypass, volume)
//   Row   4:    Horizontal divider
//   Rows  5-52: Left panel (signal chain) + Right panel (parameter editor)
//   Row  53:    Horizontal divider
//   Rows 54-59: Bottom bar (help text)
//
// Left panel:  cols  0-25  (26 chars = 208 px)
// Divider:     col  26
// Right panel: cols 27-79  (53 chars = 424 px)
//

module vga_render(
    input  wire        clk,
    input  wire        rst,
    input  wire [9:0]  pixel_x,
    input  wire [9:0]  pixel_y,
    input  wire        video_active,
    input  wire        hsync_in,
    input  wire        vsync_in,

    // System modes
    input  wire        mode_synth,
    input  wire        mode_edit,
    input  wire        tuner_enable,
    input  wire        bypass,
    input  wire        gui_mouse,

    // DSP state
    input  wire [1:0]  preamp_mode,
    input  wire        ir_enable,
    input  wire        reverb_enable,
    input  wire [3:0]  reverb_mix,
    input  wire [2:0]  volume_level,

    // Navigation
    input  wire [1:0]  focused_module,

    // Tuner
    input  wire [6:0]  midi_note,
    input  wire signed [7:0] cents,
    input  wire        pitch_valid,

    // Mouse cursor
    input  wire [9:0]  cursor_x,
    input  wire [9:0]  cursor_y,

    // VGA output
    output reg  [3:0]  vga_r,
    output reg  [3:0]  vga_g,
    output reg  [3:0]  vga_b,
    output reg         hsync_out,
    output reg         vsync_out
);

    // ================================================================
    // Character grid
    // ================================================================
    wire [6:0] cc = pixel_x[9:3];   // char col  0..79
    wire [5:0] cr = pixel_y[9:3];   // char row  0..59
    wire [2:0] sx = pixel_x[2:0];   // sub-pixel x 0..7
    wire [2:0] sy = pixel_y[2:0];   // sub-pixel y 0..7

    // ================================================================
    // Font ROM
    // ================================================================
    reg  [6:0] font_char;
    wire [7:0] font_bitmap;
    font_rom u_font(.char_code(font_char), .row(sy), .bitmap(font_bitmap));
    wire font_pixel = font_bitmap[3'd7 - sx];

    // ================================================================
    // Color palette (12-bit RGB444)
    // ================================================================
    localparam [11:0] C_BG       = 12'h111;   // dark background
    localparam [11:0] C_TOPBAR   = 12'h112;   // top/bottom bar bg
    localparam [11:0] C_LPANEL   = 12'h122;   // left panel bg
    localparam [11:0] C_RPANEL   = 12'h111;   // right panel bg
    localparam [11:0] C_MBOX     = 12'h133;   // module box bg
    localparam [11:0] C_MBOX_SEL = 12'h145;   // selected module box
    localparam [11:0] C_ACCENT_L = 12'h3B6;   // left accent bar (green)
    localparam [11:0] C_ACCENT_S = 12'h59E;   // selected accent (blue)
    localparam [11:0] C_BTN      = 12'h234;   // button bg
    localparam [11:0] C_BTN_ACT  = 12'h25A;   // active button bg
    localparam [11:0] C_DIVIDER  = 12'h223;   // divider line
    localparam [11:0] C_TEXT     = 12'hBBD;   // main text
    localparam [11:0] C_DIM      = 12'h556;   // dim text
    localparam [11:0] C_WHITE    = 12'hFFF;   // bright white
    localparam [11:0] C_GREEN    = 12'h3C6;   // ON / active
    localparam [11:0] C_RED      = 12'hD33;   // OFF / bypass
    localparam [11:0] C_ORANGE   = 12'hFA2;   // warning/edit
    localparam [11:0] C_YELLOW   = 12'hEC3;   // tuner accent
    localparam [11:0] C_BAR_BG   = 12'h222;   // bar background
    localparam [11:0] C_BAR_FILL = 12'h3B6;   // bar fill
    localparam [11:0] C_PILL_GRN = 12'h132;   // mode pill bg green
    localparam [11:0] C_PILL_RED = 12'h311;   // mode pill bg red

    // ================================================================
    // Preamp mode name (5 chars)
    // ================================================================
    reg [6:0] pname0, pname1, pname2, pname3, pname4;
    always @(*) begin
        case (preamp_mode)
            2'd0: begin pname0="C"; pname1="l"; pname2="e"; pname3="a"; pname4="n"; end
            2'd1: begin pname0="G"; pname1="l"; pname2="a"; pname3="s"; pname4="s"; end
            2'd2: begin pname0="O"; pname1="v"; pname2="e"; pname3="r"; pname4="D"; end
            2'd3: begin pname0="L"; pname1="e"; pname2="a"; pname3="d"; pname4=" "; end
        endcase
    end

    // ================================================================
    // Hex digit helper
    // ================================================================
    function [6:0] digit;
        input [3:0] v;
        digit = (v < 4'd10) ? (7'd48 + {3'd0, v}) : 7'd48;
    endfunction

    // ================================================================
    // Tuner: note name conversion
    // ================================================================
    wire [3:0] note_class  = midi_note % 7'd12;
    wire [3:0] note_octave = midi_note / 7'd12;
    reg [6:0] tn0, tn1, tnoct;  // note char0, char1 (#/space), octave digit
    always @(*) begin
        case (note_class)
            4'd0:  begin tn0="C"; tn1=" "; end
            4'd1:  begin tn0="C"; tn1="#"; end
            4'd2:  begin tn0="D"; tn1=" "; end
            4'd3:  begin tn0="D"; tn1="#"; end
            4'd4:  begin tn0="E"; tn1=" "; end
            4'd5:  begin tn0="F"; tn1=" "; end
            4'd6:  begin tn0="F"; tn1="#"; end
            4'd7:  begin tn0="G"; tn1=" "; end
            4'd8:  begin tn0="G"; tn1="#"; end
            4'd9:  begin tn0="A"; tn1=" "; end
            4'd10: begin tn0="A"; tn1="#"; end
            4'd11: begin tn0="B"; tn1=" "; end
            default: begin tn0="-"; tn1=" "; end
        endcase
        tnoct = (note_octave < 4'd10) ? (7'd48 + {3'd0, note_octave}) : "9";
    end

    wire [7:0] abs_cents = cents[7] ? (-cents) : cents;
    wire [6:0] cents_sign = cents[7] ? "-" : "+";
    wire [3:0] cents_tens = abs_cents / 8'd10;
    wire [3:0] cents_ones = abs_cents % 8'd10;

    // ================================================================
    // Mouse hover detection (char coords)
    // ================================================================
    wire [6:0] cur_cc = cursor_x[9:3];
    wire [5:0] cur_cr = cursor_y[9:3];

    // Left panel hover
    wire hover_m0 = gui_mouse && mode_edit && (cur_cc >= 7'd2 && cur_cc <= 7'd24) && (cur_cr >= 6'd8  && cur_cr <= 6'd11);
    wire hover_m1 = gui_mouse && mode_edit && (cur_cc >= 7'd2 && cur_cc <= 7'd24) && (cur_cr >= 6'd14 && cur_cr <= 6'd17);
    wire hover_m2 = gui_mouse && mode_edit && (cur_cc >= 7'd2 && cur_cc <= 7'd24) && (cur_cr >= 6'd20 && cur_cr <= 6'd23);
    wire hover_m3 = gui_mouse && mode_edit && (cur_cc >= 7'd2 && cur_cc <= 7'd24) && (cur_cr >= 6'd26 && cur_cr <= 6'd29);

    // Right panel button hover
    wire hover_row1 = gui_mouse && mode_edit && (cur_cr >= 6'd11 && cur_cr <= 6'd13);
    wire hover_row2 = gui_mouse && mode_edit && (cur_cr >= 6'd17 && cur_cr <= 6'd19);
    wire hover_btn0 = hover_row1 && (cur_cc >= 7'd29 && cur_cc <= 7'd37);
    wire hover_btn1 = hover_row1 && (cur_cc >= 7'd39 && cur_cc <= 7'd47);
    wire hover_btn2 = hover_row1 && (cur_cc >= 7'd49 && cur_cc <= 7'd57);
    wire hover_btn3 = hover_row1 && (cur_cc >= 7'd59 && cur_cc <= 7'd67);
    wire hover_sminus1 = hover_row1 && (cur_cc >= 7'd29 && cur_cc <= 7'd31);
    wire hover_splus1  = hover_row1 && (cur_cc >= 7'd53 && cur_cc <= 7'd55);
    wire hover_sminus2 = hover_row2 && (cur_cc >= 7'd29 && cur_cc <= 7'd31);
    wire hover_splus2  = hover_row2 && (cur_cc >= 7'd53 && cur_cc <= 7'd55);

    localparam [11:0] C_HOVER = 12'h234;  // hover highlight

    // ================================================================
    // Region flags
    // ================================================================
    wire in_topbar  = (cr <= 6'd3);
    wire in_botbar  = (cr >= 6'd54);
    wire in_hdiv    = (cr == 6'd4 || cr == 6'd53);
    wire in_left    = (cr >= 6'd5 && cr <= 6'd52 && cc <= 7'd25);
    wire in_vdiv    = (cr >= 6'd5 && cr <= 6'd52 && cc == 7'd26);
    wire in_right   = (cr >= 6'd5 && cr <= 6'd52 && cc >= 7'd27);

    // Left-panel module box detection
    reg        in_mbox;
    reg  [1:0] mbox_id;
    reg  [1:0] mbox_row;  // 0-3 within box

    always @(*) begin
        in_mbox  = 1'b0;
        mbox_id  = 2'd0;
        mbox_row = 2'd0;
        if (cc >= 7'd2 && cc <= 7'd24) begin
            if (cr >= 6'd8  && cr <= 6'd11) begin in_mbox=1; mbox_id=0; mbox_row=cr[1:0]; end
            if (cr >= 6'd14 && cr <= 6'd17) begin in_mbox=1; mbox_id=1; mbox_row=cr[1:0]-2'd2; end
            if (cr >= 6'd20 && cr <= 6'd23) begin in_mbox=1; mbox_id=2; mbox_row=cr[1:0]; end
            if (cr >= 6'd26 && cr <= 6'd29) begin in_mbox=1; mbox_id=3; mbox_row=cr[1:0]-2'd2; end
        end
    end

    wire mbox_selected = (mbox_id == focused_module);

    // Arrow rows between boxes
    wire in_arrow = (cc == 7'd13) &&
                    (cr == 6'd12 || cr == 6'd18 || cr == 6'd24);

    // Right-panel button detection
    wire in_rbtn_row1 = in_right && (cr >= 6'd11 && cr <= 6'd13);
    wire in_rbtn_row2 = in_right && (cr >= 6'd17 && cr <= 6'd19);

    // Button column ranges
    wire in_btn0 = (cc >= 7'd29 && cc <= 7'd37);
    wire in_btn1 = (cc >= 7'd39 && cc <= 7'd47);
    wire in_btn2 = (cc >= 7'd49 && cc <= 7'd57);
    wire in_btn3 = (cc >= 7'd59 && cc <= 7'd67);

    // Slider elements
    wire in_sminus = (cc >= 7'd29 && cc <= 7'd31);
    wire in_splus  = (cc >= 7'd53 && cc <= 7'd55);
    wire in_sbar   = (cc >= 7'd34 && cc <= 7'd50); // 17 cols bar area

    // ================================================================
    // Main rendering logic
    // ================================================================
    reg [11:0] fg_color, bg_color;

    always @(*) begin
        font_char = " ";
        fg_color  = C_DIM;
        bg_color  = C_BG;

        // ============================================================
        // TOP BAR (rows 0-3)
        // ============================================================
        if (in_topbar) begin
            bg_color = C_TOPBAR;

            // Row 1: Mode pill
            if (cr == 6'd1) begin
                if (bypass) begin
                    if (cc >= 7'd2 && cc <= 7'd9) begin
                        bg_color = C_PILL_RED;
                        fg_color = C_RED;
                        case (cc)
                            7'd3: font_char = "B"; 7'd4: font_char = "Y";
                            7'd5: font_char = "P"; 7'd6: font_char = "A";
                            7'd7: font_char = "S"; 7'd8: font_char = "S";
                            default: font_char = " ";
                        endcase
                    end
                end else begin
                    if (cc >= 7'd2 && cc <= 7'd9) begin
                        bg_color = C_PILL_GRN;
                        fg_color = C_GREEN;
                        case (cc)
                            7'd3: font_char = "G"; 7'd4: font_char = "U";
                            7'd5: font_char = "I"; 7'd6: font_char = "T";
                            7'd7: font_char = "A"; 7'd8: font_char = "R";
                            default: font_char = " ";
                        endcase
                    end
                end

                // Perf/Edit indicator
                if (!mode_edit) begin
                    if (cc >= 7'd12 && cc <= 7'd15) begin
                        fg_color = C_GREEN;
                        case (cc)
                            7'd12: font_char = "P"; 7'd13: font_char = "e";
                            7'd14: font_char = "r"; 7'd15: font_char = "f";
                        endcase
                    end
                end else begin
                    if (cc >= 7'd12 && cc <= 7'd15) begin
                        fg_color = C_ORANGE;
                        case (cc)
                            7'd12: font_char = "E"; 7'd13: font_char = "d";
                            7'd14: font_char = "i"; 7'd15: font_char = "t";
                        endcase
                    end
                end

                // Tuner indicator
                if (tuner_enable && cc >= 7'd19 && cc <= 7'd23) begin
                    fg_color = C_YELLOW;
                    case (cc)
                        7'd19: font_char = "T"; 7'd20: font_char = "U";
                        7'd21: font_char = "N"; 7'd22: font_char = "E";
                        7'd23: font_char = "R";
                    endcase
                end

                // Volume: right side
                if (cc >= 7'd66 && cc <= 7'd78) begin
                    fg_color = C_DIM;
                    case (cc)
                        7'd66: font_char = "V"; 7'd67: font_char = "o";
                        7'd68: font_char = "l"; 7'd69: font_char = ":";
                        7'd70: begin font_char = digit(volume_level); fg_color = C_TEXT; end
                        default: font_char = " ";
                    endcase
                end
            end

            // Row 2: Volume bar
            if (cr == 6'd2) begin
                if (cc >= 7'd66 && cc <= 7'd78) begin
                    // 7 segments at cols 66-72
                    if (cc >= 7'd66 && cc <= 7'd72) begin
                        font_char = " ";
                        if ((cc - 7'd66) < {4'd0, volume_level})
                            bg_color = C_BAR_FILL;
                        else
                            bg_color = C_BAR_BG;
                    end
                end
            end
        end

        // ============================================================
        // HORIZONTAL DIVIDERS (rows 4, 53)
        // ============================================================
        if (in_hdiv) begin
            bg_color = (sy == 3'd3 || sy == 3'd4) ? C_DIVIDER : C_BG;
        end

        // ============================================================
        // VERTICAL DIVIDER (col 26)
        // ============================================================
        if (in_vdiv) begin
            bg_color = (sx == 3'd3 || sx == 3'd4) ? C_DIVIDER : C_BG;
        end

        // ============================================================
        // LEFT PANEL (rows 5-52, cols 0-25)
        // ============================================================
        if (in_left && !in_vdiv) begin
            bg_color = C_LPANEL;

            // Header
            if (cr == 6'd6) begin
                fg_color = C_DIM;
                case (cc)
                    7'd4: font_char = "S"; 7'd5: font_char = "I";
                    7'd6: font_char = "G"; 7'd7: font_char = "N";
                    7'd8: font_char = "A"; 7'd9: font_char = "L";
                    7'd11: font_char = "C"; 7'd12: font_char = "H";
                    7'd13: font_char = "A"; 7'd14: font_char = "I";
                    7'd15: font_char = "N";
                    default: ;
                endcase
            end

            // Module boxes
            if (in_mbox) begin
                // Hover highlight (mouse over non-selected box)
                bg_color = mbox_selected ? C_MBOX_SEL :
                           ((hover_m0 && mbox_id==0) || (hover_m1 && mbox_id==1) ||
                            (hover_m2 && mbox_id==2) || (hover_m3 && mbox_id==3))
                           ? C_HOVER : C_MBOX;

                // Left accent bar (col 2)
                if (cc == 7'd2)
                    bg_color = mbox_selected ? C_ACCENT_S : C_ACCENT_L;

                // Box content
                if (mbox_row == 2'd0) begin
                    // Row 0: module name
                    fg_color = mbox_selected ? C_WHITE : C_TEXT;
                    case (mbox_id)
                        2'd0: case (cc) // PREAMP
                            7'd4: font_char = "P"; 7'd5: font_char = "R";
                            7'd6: font_char = "E"; 7'd7: font_char = "A";
                            7'd8: font_char = "M"; 7'd9: font_char = "P";
                            default: ;
                        endcase
                        2'd1: case (cc) // IR CAB
                            7'd4: font_char = "I"; 7'd5: font_char = "R";
                            7'd7: font_char = "C"; 7'd8: font_char = "A";
                            7'd9: font_char = "B";
                            default: ;
                        endcase
                        2'd2: case (cc) // REVERB
                            7'd4: font_char = "R"; 7'd5: font_char = "E";
                            7'd6: font_char = "V"; 7'd7: font_char = "E";
                            7'd8: font_char = "R"; 7'd9: font_char = "B";
                            default: ;
                        endcase
                        2'd3: case (cc) // VOLUME
                            7'd4: font_char = "V"; 7'd5: font_char = "O";
                            7'd6: font_char = "L"; 7'd7: font_char = "U";
                            7'd8: font_char = "M"; 7'd9: font_char = "E";
                            default: ;
                        endcase
                    endcase
                end

                if (mbox_row == 2'd1) begin
                    // Row 1: key parameter
                    fg_color = mbox_selected ? C_GREEN : C_DIM;
                    case (mbox_id)
                        2'd0: begin // Preamp mode name
                            case (cc)
                                7'd4: font_char = pname0; 7'd5: font_char = pname1;
                                7'd6: font_char = pname2; 7'd7: font_char = pname3;
                                7'd8: font_char = pname4;
                                default: ;
                            endcase
                        end
                        2'd1: begin // IR on/off
                            fg_color = ir_enable ? C_GREEN : C_RED;
                            case (cc)
                                7'd4: font_char = ir_enable ? "O" : "O";
                                7'd5: font_char = ir_enable ? "N" : "F";
                                7'd6: font_char = ir_enable ? " " : "F";
                                default: ;
                            endcase
                        end
                        2'd2: begin // Reverb mix + on/off
                            if (reverb_enable) begin
                                fg_color = C_GREEN;
                                case (cc)
                                    7'd4: font_char = "M"; 7'd5: font_char = "i";
                                    7'd6: font_char = "x"; 7'd7: font_char = ":";
                                    7'd8: font_char = digit(reverb_mix);
                                    default: ;
                                endcase
                            end else begin
                                fg_color = C_RED;
                                case (cc)
                                    7'd4: font_char = "O"; 7'd5: font_char = "F";
                                    7'd6: font_char = "F";
                                    default: ;
                                endcase
                            end
                        end
                        2'd3: begin // Volume level
                            fg_color = C_GREEN;
                            case (cc)
                                7'd4: font_char = digit(volume_level);
                                7'd5: font_char = "/";
                                7'd6: font_char = "7";
                                default: ;
                            endcase
                        end
                    endcase
                end

                if (mbox_row == 2'd2) begin
                    // Row 2: mini bar (volume/reverb) or status dot
                    if (mbox_id == 2'd3 && cc >= 7'd4 && cc <= 7'd17) begin
                        // Volume mini bar: 14 cols, filled = level*2
                        font_char = " ";
                        if ((cc - 7'd4) < {1'b0, volume_level, 1'b0})
                            bg_color = mbox_selected ? 12'h3C7 : C_BAR_FILL;
                        else
                            bg_color = C_BAR_BG;
                    end
                    if (mbox_id == 2'd2 && reverb_enable && cc >= 7'd4 && cc <= 7'd18) begin
                        // Reverb mini bar: 15 cols, filled = reverb_mix
                        font_char = " ";
                        if ((cc - 7'd4) < {3'd0, reverb_mix})
                            bg_color = mbox_selected ? 12'h3C7 : C_BAR_FILL;
                        else
                            bg_color = C_BAR_BG;
                    end
                end
            end

            // Arrows between boxes
            if (in_arrow) begin
                font_char = "|";
                fg_color = C_DIM;
                bg_color = C_LPANEL;
            end
        end

        // ============================================================
        // RIGHT PANEL (rows 5-52, cols 27-79)
        // ============================================================
        if (in_right) begin
            bg_color = C_RPANEL;

          if (tuner_enable) begin
            // ============================================================
            // TUNER DISPLAY (overrides right panel when tuner active)
            // ============================================================

            // Title (row 6)
            if (cr == 6'd6) begin
                fg_color = C_YELLOW;
                case (cc)
                    7'd29: font_char = "T"; 7'd30: font_char = "U";
                    7'd31: font_char = "N"; 7'd32: font_char = "E";
                    7'd33: font_char = "R";
                    default: ;
                endcase
            end

            // Divider (row 7)
            if (cr == 6'd7 && cc >= 7'd28 && cc <= 7'd78)
                bg_color = (sy == 3'd4) ? C_DIVIDER : C_RPANEL;

            if (!pitch_valid) begin
                // No signal — show "---"
                if (cr == 6'd14) begin
                    fg_color = C_DIM;
                    case (cc)
                        7'd49: font_char = "-"; 7'd50: font_char = "-";
                        7'd51: font_char = "-";
                        default: ;
                    endcase
                end
                if (cr == 6'd16) begin
                    fg_color = C_DIM;
                    case (cc)
                        7'd43: font_char = "N"; 7'd44: font_char = "o";
                        7'd46: font_char = "s"; 7'd47: font_char = "i";
                        7'd48: font_char = "g"; 7'd49: font_char = "n";
                        7'd50: font_char = "a"; 7'd51: font_char = "l";
                        default: ;
                    endcase
                end
            end else begin
                // Note name — large, centered (rows 11-12)
                if (cr == 6'd11) begin
                    fg_color = C_WHITE;
                    case (cc)
                        7'd49: font_char = tn0;
                        7'd50: font_char = tn1;
                        7'd51: font_char = tnoct;
                        default: ;
                    endcase
                end

                // Cents display (row 14)
                if (cr == 6'd14) begin
                    fg_color = (abs_cents < 8'd5) ? C_GREEN : (abs_cents < 8'd15) ? C_YELLOW : C_RED;
                    case (cc)
                        7'd47: font_char = cents_sign;
                        7'd48: font_char = (cents_tens > 0) ? digit(cents_tens) : " ";
                        7'd49: font_char = digit(cents_ones);
                        7'd50: font_char = "c";
                        default: ;
                    endcase
                end

                // "IN TUNE" when |cents| < 5
                if (cr == 6'd16 && abs_cents < 8'd5) begin
                    fg_color = C_GREEN;
                    case (cc)
                        7'd45: font_char = "I"; 7'd46: font_char = "N";
                        7'd48: font_char = "T"; 7'd49: font_char = "U";
                        7'd50: font_char = "N"; 7'd51: font_char = "E";
                        default: ;
                    endcase
                end

                // Tuner bar (row 19): center = col 50, extends left/right
                // 21 columns wide: cols 40-60, center at 50
                if (cr == 6'd19 && cc >= 7'd40 && cc <= 7'd60) begin
                    font_char = " ";
                    if (cc == 7'd50) begin
                        // Center marker
                        bg_color = C_DIVIDER;
                    end else begin
                        bg_color = C_BAR_BG;
                        begin : tuner_bar
                            reg [6:0] bar_pos;
                            reg [3:0] bar_ext;
                            bar_pos = cc - 7'd40;  // 0-20, center at 10
                            bar_ext = (abs_cents > 8'd40) ? 4'd10 :
                                      abs_cents[6:2];  // /4, max 10
                            if (cents[7]) begin
                                // Flat: fill left of center
                                if (bar_pos < 7'd10 && (7'd10 - bar_pos) <= {3'd0, bar_ext})
                                    bg_color = (abs_cents < 8'd5) ? C_GREEN :
                                               (abs_cents < 8'd15) ? C_YELLOW : C_RED;
                            end else begin
                                // Sharp: fill right of center
                                if (bar_pos > 7'd10 && (bar_pos - 7'd10) <= {3'd0, bar_ext})
                                    bg_color = (abs_cents < 8'd5) ? C_GREEN :
                                               (abs_cents < 8'd15) ? C_YELLOW : C_RED;
                            end
                        end
                    end
                end

                // Scale labels (row 21)
                if (cr == 6'd21) begin
                    fg_color = C_DIM;
                    if (cc == 7'd40) font_char = "b";
                    if (cc == 7'd50) font_char = "|";
                    if (cc == 7'd60) font_char = "#";
                end
            end

          end else begin
            // ============================================================
            // NORMAL RIGHT PANEL (parameter editor)
            // ============================================================

            // Module title (row 6)
            if (cr == 6'd6) begin
                fg_color = C_WHITE;
                case (focused_module)
                    2'd0: case (cc)
                        7'd29: font_char = "P"; 7'd30: font_char = "R";
                        7'd31: font_char = "E"; 7'd32: font_char = "A";
                        7'd33: font_char = "M"; 7'd34: font_char = "P";
                        default: ;
                    endcase
                    2'd1: case (cc)
                        7'd29: font_char = "I"; 7'd30: font_char = "R";
                        7'd32: font_char = "C"; 7'd33: font_char = "A";
                        7'd34: font_char = "B"; 7'd35: font_char = "I";
                        7'd36: font_char = "N"; 7'd37: font_char = "E";
                        7'd38: font_char = "T";
                        default: ;
                    endcase
                    2'd2: case (cc)
                        7'd29: font_char = "R"; 7'd30: font_char = "E";
                        7'd31: font_char = "V"; 7'd32: font_char = "E";
                        7'd33: font_char = "R"; 7'd34: font_char = "B";
                        default: ;
                    endcase
                    2'd3: case (cc)
                        7'd29: font_char = "V"; 7'd30: font_char = "O";
                        7'd31: font_char = "L"; 7'd32: font_char = "U";
                        7'd33: font_char = "M"; 7'd34: font_char = "E";
                        default: ;
                    endcase
                endcase
            end

            // Divider under title (row 7) — thin line
            if (cr == 6'd7 && cc >= 7'd28 && cc <= 7'd78)
                bg_color = (sy == 3'd4) ? C_DIVIDER : C_RPANEL;

            // Section label (row 9)
            if (cr == 6'd9) begin
                fg_color = C_DIM;
                case (focused_module)
                    2'd0: case (cc) // "Amp Model"
                        7'd29: font_char = "A"; 7'd30: font_char = "m";
                        7'd31: font_char = "p"; 7'd33: font_char = "M";
                        7'd34: font_char = "o"; 7'd35: font_char = "d";
                        7'd36: font_char = "e"; 7'd37: font_char = "l";
                        default: ;
                    endcase
                    2'd1: case (cc) // "Status"
                        7'd29: font_char = "S"; 7'd30: font_char = "t";
                        7'd31: font_char = "a"; 7'd32: font_char = "t";
                        7'd33: font_char = "u"; 7'd34: font_char = "s";
                        default: ;
                    endcase
                    2'd2: case (cc) // "Status"
                        7'd29: font_char = "S"; 7'd30: font_char = "t";
                        7'd31: font_char = "a"; 7'd32: font_char = "t";
                        7'd33: font_char = "u"; 7'd34: font_char = "s";
                        default: ;
                    endcase
                    2'd3: case (cc) // "Output Level"
                        7'd29: font_char = "O"; 7'd30: font_char = "u";
                        7'd31: font_char = "t"; 7'd32: font_char = "p";
                        7'd33: font_char = "u"; 7'd34: font_char = "t";
                        7'd36: font_char = "L"; 7'd37: font_char = "e";
                        7'd38: font_char = "v"; 7'd39: font_char = "e";
                        7'd40: font_char = "l";
                        default: ;
                    endcase
                endcase
            end

            // ---- Primary buttons (rows 11-13) ----
            if (in_rbtn_row1) begin
                case (focused_module)

                // == PREAMP: 4 mode buttons ==
                2'd0: begin
                    if (in_btn0) begin
                        bg_color = (preamp_mode == 2'd0) ? C_BTN_ACT : hover_btn0 ? C_HOVER : C_BTN;
                        fg_color = (preamp_mode == 2'd0) ? C_WHITE : C_TEXT;
                        if (cr == 6'd12) case (cc)
                            7'd30: font_char = "C"; 7'd31: font_char = "l";
                            7'd32: font_char = "e"; 7'd33: font_char = "a";
                            7'd34: font_char = "n";
                            default: ;
                        endcase
                    end
                    if (in_btn1) begin
                        bg_color = (preamp_mode == 2'd1) ? C_BTN_ACT : hover_btn1 ? C_HOVER : C_BTN;
                        fg_color = (preamp_mode == 2'd1) ? C_WHITE : C_TEXT;
                        if (cr == 6'd12) case (cc)
                            7'd40: font_char = "G"; 7'd41: font_char = "l";
                            7'd42: font_char = "a"; 7'd43: font_char = "s";
                            7'd44: font_char = "s";
                            default: ;
                        endcase
                    end
                    if (in_btn2) begin
                        bg_color = (preamp_mode == 2'd2) ? C_BTN_ACT : hover_btn2 ? C_HOVER : C_BTN;
                        fg_color = (preamp_mode == 2'd2) ? C_WHITE : C_TEXT;
                        if (cr == 6'd12) case (cc)
                            7'd51: font_char = "O"; 7'd52: font_char = "v";
                            7'd53: font_char = "e"; 7'd54: font_char = "r";
                            7'd55: font_char = "D";
                            default: ;
                        endcase
                    end
                    if (in_btn3) begin
                        bg_color = (preamp_mode == 2'd3) ? C_BTN_ACT : hover_btn3 ? C_HOVER : C_BTN;
                        fg_color = (preamp_mode == 2'd3) ? C_WHITE : C_TEXT;
                        if (cr == 6'd12) case (cc)
                            7'd61: font_char = "L"; 7'd62: font_char = "e";
                            7'd63: font_char = "a"; 7'd64: font_char = "d";
                            default: ;
                        endcase
                    end
                end

                // == IR: ON / OFF buttons ==
                2'd1: begin
                    if (in_btn0) begin
                        bg_color = ir_enable ? C_BTN_ACT : hover_btn0 ? C_HOVER : C_BTN;
                        fg_color = ir_enable ? C_WHITE : C_TEXT;
                        if (cr == 6'd12) case (cc)
                            7'd32: font_char = "O"; 7'd33: font_char = "N";
                            default: ;
                        endcase
                    end
                    if (in_btn1) begin
                        bg_color = !ir_enable ? C_BTN_ACT : hover_btn1 ? C_HOVER : C_BTN;
                        fg_color = !ir_enable ? C_WHITE : C_TEXT;
                        if (cr == 6'd12) case (cc)
                            7'd41: font_char = "O"; 7'd42: font_char = "F";
                            7'd43: font_char = "F";
                            default: ;
                        endcase
                    end
                end

                // == REVERB: ON / OFF buttons ==
                2'd2: begin
                    if (in_btn0) begin
                        bg_color = reverb_enable ? C_BTN_ACT : hover_btn0 ? C_HOVER : C_BTN;
                        fg_color = reverb_enable ? C_WHITE : C_TEXT;
                        if (cr == 6'd12) case (cc)
                            7'd32: font_char = "O"; 7'd33: font_char = "N";
                            default: ;
                        endcase
                    end
                    if (in_btn1) begin
                        bg_color = !reverb_enable ? C_BTN_ACT : hover_btn1 ? C_HOVER : C_BTN;
                        fg_color = !reverb_enable ? C_WHITE : C_TEXT;
                        if (cr == 6'd12) case (cc)
                            7'd41: font_char = "O"; 7'd42: font_char = "F";
                            7'd43: font_char = "F";
                            default: ;
                        endcase
                    end
                end

                // == VOLUME: [-] bar [+] ==
                2'd3: begin
                    if (in_sminus) begin
                        bg_color = hover_sminus1 ? C_HOVER : C_BTN;
                        fg_color = C_TEXT;
                        if (cr == 6'd12 && cc == 7'd30) font_char = "-";
                    end
                    if (in_splus) begin
                        bg_color = hover_splus1 ? C_HOVER : C_BTN;
                        fg_color = C_TEXT;
                        if (cr == 6'd12 && cc == 7'd54) font_char = "+";
                    end
                    // Bar (cols 34-50 = 17 cols, vol 0-7 maps to 0-14)
                    if (in_sbar && cr == 6'd12) begin
                        font_char = " ";
                        if ((cc - 7'd34) < {1'b0, volume_level, 1'b0})
                            bg_color = C_BAR_FILL;
                        else
                            bg_color = C_BAR_BG;
                    end
                    // Value text
                    if (cr == 6'd12) begin
                        if (cc == 7'd57) begin font_char = digit(volume_level); fg_color = C_TEXT; end
                        if (cc == 7'd58) begin font_char = "/"; fg_color = C_DIM; end
                        if (cc == 7'd59) begin font_char = "7"; fg_color = C_DIM; end
                    end
                end

                endcase
            end

            // ---- Reverb secondary section (rows 15-19) ----
            if (focused_module == 2'd2) begin
                // Label (row 15)
                if (cr == 6'd15) begin
                    fg_color = C_DIM;
                    case (cc)
                        7'd29: font_char = "M"; 7'd30: font_char = "i";
                        7'd31: font_char = "x"; 7'd33: font_char = "L";
                        7'd34: font_char = "e"; 7'd35: font_char = "v";
                        7'd36: font_char = "e"; 7'd37: font_char = "l";
                        default: ;
                    endcase
                end

                // [-] bar [+] (rows 17-19)
                if (in_rbtn_row2) begin
                    if (in_sminus) begin
                        bg_color = hover_sminus2 ? C_HOVER : C_BTN;
                        fg_color = C_TEXT;
                        if (cr == 6'd18 && cc == 7'd30) font_char = "-";
                    end
                    if (in_splus) begin
                        bg_color = hover_splus2 ? C_HOVER : C_BTN;
                        fg_color = C_TEXT;
                        if (cr == 6'd18 && cc == 7'd54) font_char = "+";
                    end
                    if (in_sbar && cr == 6'd18) begin
                        font_char = " ";
                        if ((cc - 7'd34) < {3'd0, reverb_mix})
                            bg_color = C_BAR_FILL;
                        else
                            bg_color = C_BAR_BG;
                    end
                    // Value
                    if (cr == 6'd18) begin
                        if (cc == 7'd57) begin
                            font_char = (reverb_mix >= 4'd10) ? "1" : " ";
                            fg_color = C_TEXT;
                        end
                        if (cc == 7'd58) begin
                            font_char = (reverb_mix >= 4'd10) ?
                                digit(reverb_mix - 4'd10) : digit(reverb_mix);
                            fg_color = C_TEXT;
                        end
                        if (cc == 7'd59) begin font_char = "/"; fg_color = C_DIM; end
                        if (cc == 7'd60) begin font_char = "1"; fg_color = C_DIM; end
                        if (cc == 7'd61) begin font_char = "5"; fg_color = C_DIM; end
                    end
                end
            end
          end // else (normal right panel)
        end // if (in_right)

        // ============================================================
        // BOTTOM BAR (rows 54-59)
        // ============================================================
        if (in_botbar) begin
            bg_color = C_TOPBAR;

            // Row 56: help text
            if (cr == 6'd56) begin
                fg_color = C_DIM;
                if (!mode_edit) begin
                    // "U/D:Vol  L/R:Module  C:Toggle"
                    case (cc)
                        7'd3:  font_char = "U"; 7'd4:  font_char = "/";
                        7'd5:  font_char = "D"; 7'd6:  font_char = ":";
                        7'd7:  font_char = "V"; 7'd8:  font_char = "o";
                        7'd9:  font_char = "l";
                        7'd12: font_char = "L"; 7'd13: font_char = "/";
                        7'd14: font_char = "R"; 7'd15: font_char = ":";
                        7'd16: font_char = "M"; 7'd17: font_char = "o";
                        7'd18: font_char = "d"; 7'd19: font_char = "u";
                        7'd20: font_char = "l"; 7'd21: font_char = "e";
                        7'd24: font_char = "C"; 7'd25: font_char = ":";
                        7'd26: font_char = "T"; 7'd27: font_char = "o";
                        7'd28: font_char = "g"; 7'd29: font_char = "g";
                        7'd30: font_char = "l"; 7'd31: font_char = "e";
                        default: ;
                    endcase
                end else begin
                    // "U/D:Adjust  L/R:Module  C:Toggle  Mouse:Click"
                    case (cc)
                        7'd3:  font_char = "U"; 7'd4:  font_char = "/";
                        7'd5:  font_char = "D"; 7'd6:  font_char = ":";
                        7'd7:  font_char = "A"; 7'd8:  font_char = "d";
                        7'd9:  font_char = "j";
                        7'd12: font_char = "L"; 7'd13: font_char = "/";
                        7'd14: font_char = "R"; 7'd15: font_char = ":";
                        7'd16: font_char = "M"; 7'd17: font_char = "o";
                        7'd18: font_char = "d"; 7'd19: font_char = "u";
                        7'd20: font_char = "l"; 7'd21: font_char = "e";
                        7'd24: font_char = "C"; 7'd25: font_char = ":";
                        7'd26: font_char = "T"; 7'd27: font_char = "o";
                        7'd28: font_char = "g"; 7'd29: font_char = "g";
                        7'd30: font_char = "l"; 7'd31: font_char = "e";
                        default: ;
                    endcase
                    if (gui_mouse) begin
                        case (cc)
                            7'd44: font_char = "M"; 7'd45: font_char = "o";
                            7'd46: font_char = "u"; 7'd47: font_char = "s";
                            7'd48: font_char = "e"; 7'd49: font_char = ":";
                            7'd50: begin font_char = "O"; fg_color = C_GREEN; end
                            7'd51: begin font_char = "N"; fg_color = C_GREEN; end
                            default: ;
                        endcase
                    end
                end
            end

            // Row 58: mode tags
            if (cr == 6'd58) begin
                fg_color = C_DIM;
                // SW indicators
                case (cc)
                    7'd60: font_char = "S"; 7'd61: font_char = "W";
                    7'd62: font_char = ":";
                    7'd63: begin font_char = bypass ? "B" : " "; fg_color = bypass ? C_RED : C_DIM; end
                    7'd64: begin font_char = tuner_enable ? "T" : " "; fg_color = tuner_enable ? C_YELLOW : C_DIM; end
                    7'd65: begin font_char = mode_edit ? "E" : "P"; fg_color = mode_edit ? C_ORANGE : C_GREEN; end
                    7'd66: begin font_char = gui_mouse ? "M" : " "; fg_color = gui_mouse ? C_GREEN : C_DIM; end
                    default: ;
                endcase
            end
        end

        // ============================================================
        // Force black outside active video
        // ============================================================
        if (!video_active) begin
            fg_color = 12'h000;
            bg_color = 12'h000;
        end
    end

    // ================================================================
    // Pixel color: text foreground or background
    // ================================================================
    wire [11:0] pixel_color = font_pixel ? fg_color : bg_color;

    // ================================================================
    // Mouse cursor overlay (12x8 arrow sprite)
    // ================================================================
    wire [9:0] cdx = pixel_x - cursor_x;
    wire [9:0] cdy = pixel_y - cursor_y;
    wire in_cur = (pixel_x >= cursor_x) && (cdx < 10'd8)
               && (pixel_y >= cursor_y) && (cdy < 10'd12);

    reg [7:0] cur_bits;
    always @(*) begin
        case (cdy[3:0])
            4'd0:    cur_bits = 8'b10000000;
            4'd1:    cur_bits = 8'b11000000;
            4'd2:    cur_bits = 8'b11100000;
            4'd3:    cur_bits = 8'b11110000;
            4'd4:    cur_bits = 8'b11111000;
            4'd5:    cur_bits = 8'b11111100;
            4'd6:    cur_bits = 8'b11111110;
            4'd7:    cur_bits = 8'b11111111;
            4'd8:    cur_bits = 8'b11111000;
            4'd9:    cur_bits = 8'b00011000;
            4'd10:   cur_bits = 8'b00001100;
            4'd11:   cur_bits = 8'b00000100;
            default: cur_bits = 8'b00000000;
        endcase
    end

    wire cur_pixel = in_cur && video_active && cur_bits[3'd7 - cdx[2:0]];
    wire [11:0] final_color = cur_pixel ? C_WHITE : pixel_color;

    // ================================================================
    // Output register (pipeline-matched)
    // ================================================================
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            vga_r <= 4'd0; vga_g <= 4'd0; vga_b <= 4'd0;
            hsync_out <= 1'b1; vsync_out <= 1'b1;
        end else begin
            vga_r     <= final_color[11:8];
            vga_g     <= final_color[7:4];
            vga_b     <= final_color[3:0];
            hsync_out <= hsync_in;
            vsync_out <= vsync_in;
        end
    end

endmodule

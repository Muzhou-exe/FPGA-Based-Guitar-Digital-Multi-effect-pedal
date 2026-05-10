`timescale 1ns / 1ps
//
// button_ctrl.v — Performance + Edit mode button controller
//
// Performance mode (perf_mode=1):
//   btnC  = tap tempo (delay)
//   U/D   = volume ±1
//   L/R   = preamp mode cycle
//
// Edit mode (perf_mode=0):
//   btnC  = toggle Home / Edit page
//   L/R   = navigate modules (0-4)
//   U/D   = adjust focused parameter
//   (Delay module: manual ±10ms or tap via btnU)
//

module button_ctrl(
    input  wire       clk,
    input  wire       rst,
    input  wire       btnC,
    input  wire       btnU,
    input  wire       btnD,
    input  wire       btnL,
    input  wire       btnR,
    input  wire       perf_mode,       // 1=performance, 0=edit
    input  wire       delay_mode,      // 0=manual, 1=tap (edit only)

    output reg        mode_edit,
    output reg [2:0]  focused_module,   // 0-4
    output reg [1:0]  preamp_mode,
    output reg        ir_enable,
    output reg        reverb_enable,
    output reg [2:0]  volume_level,
    output reg [9:0]  delay_ms          // 20-667
);

    wire bc_db, bu_db, bd_db, bl_db, br_db;
    wire bc_p,  bu_p,  bd_p,  bl_p,  br_p;

    debounce dC (.clk(clk),.rst(rst),.noisy_in(btnC),.clean_out(bc_db));
    debounce dU (.clk(clk),.rst(rst),.noisy_in(btnU),.clean_out(bu_db));
    debounce dD (.clk(clk),.rst(rst),.noisy_in(btnD),.clean_out(bd_db));
    debounce dL (.clk(clk),.rst(rst),.noisy_in(btnL),.clean_out(bl_db));
    debounce dR (.clk(clk),.rst(rst),.noisy_in(btnR),.clean_out(br_db));

    one_pulse pC (.clk(clk),.rst(rst),.in_sig(bc_db),.pulse_out(bc_p));
    one_pulse pU (.clk(clk),.rst(rst),.in_sig(bu_db),.pulse_out(bu_p));
    one_pulse pD (.clk(clk),.rst(rst),.in_sig(bd_db),.pulse_out(bd_p));
    one_pulse pL (.clk(clk),.rst(rst),.in_sig(bl_db),.pulse_out(bl_p));
    one_pulse pR (.clk(clk),.rst(rst),.in_sig(br_db),.pulse_out(br_p));

    // Tap source: perf=btnC always; edit=btnU when on Delay+tap mode
    wire tap_trigger = perf_mode ? bc_p :
                       (bu_p && focused_module == 3'd4 && delay_mode);

    reg [16:0] ms_pre;
    reg [9:0]  tap_cnt;
    reg        tap_armed;
    reg        tap_done;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            ms_pre<=0; tap_cnt<=0; tap_armed<=0; tap_done<=0;
        end else begin
            tap_done <= 1'b0;

            if (tap_armed) begin
                if (ms_pre == 17'd99999) begin
                    ms_pre <= 17'd0;
                    if (tap_cnt < 10'd999)
                        tap_cnt <= tap_cnt + 10'd1;
                    else
                        tap_armed <= 1'b0;  // timeout 1s
                end else
                    ms_pre <= ms_pre + 17'd1;
            end

            if (tap_trigger) begin
                if (!tap_armed) begin
                    tap_cnt   <= 10'd0;
                    ms_pre    <= 17'd0;
                    tap_armed <= 1'b1;
                end else begin
                    tap_done  <= 1'b1;
                    tap_armed <= 1'b0;
                end
            end
        end
    end

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            mode_edit      <= 1'b0;
            focused_module <= 3'd0;
            preamp_mode    <= 2'd0;
            ir_enable      <= 1'b1;
            reverb_enable  <= 1'b0;
            volume_level   <= 3'd4;
            delay_ms       <= 10'd341;
        end else begin

            // ── Tap tempo capture (both modes) ──
            if (tap_done && tap_cnt >= 10'd20 && tap_cnt <= 10'd667)
                delay_ms <= tap_cnt;

            if (perf_mode) begin
                // ════ PERFORMANCE MODE ════
                // U/D = volume
                if (bu_p && volume_level < 3'd7)
                    volume_level <= volume_level + 3'd1;
                if (bd_p && volume_level > 3'd0)
                    volume_level <= volume_level - 3'd1;

                // L/R = preamp mode cycle
                if (bl_p) preamp_mode <= preamp_mode - 2'd1;
                if (br_p) preamp_mode <= preamp_mode + 2'd1;

                // btnC = tap tempo (handled above)

            end else begin
                // ════ EDIT MODE ════
                // btnC: toggle Home / Edit
                if (bc_p)
                    mode_edit <= ~mode_edit;

                // L/R: navigate modules
                if (bl_p && focused_module > 3'd0)
                    focused_module <= focused_module - 3'd1;
                if (br_p && focused_module < 3'd4)
                    focused_module <= focused_module + 3'd1;

                // U/D: adjust focused parameter
                case (focused_module)
                    3'd0: begin  // Preamp
                        if (bu_p) preamp_mode <= preamp_mode + 2'd1;
                        if (bd_p) preamp_mode <= preamp_mode - 2'd1;
                    end
                    3'd1: begin  // IR
                        if (bu_p | bd_p) ir_enable <= ~ir_enable;
                    end
                    3'd2: begin  // Reverb
                        if (bu_p | bd_p) reverb_enable <= ~reverb_enable;
                    end
                    3'd3: begin  // Volume
                        if (bu_p && volume_level < 3'd7)
                            volume_level <= volume_level + 3'd1;
                        if (bd_p && volume_level > 3'd0)
                            volume_level <= volume_level - 3'd1;
                    end
                    3'd4: begin  // Delay
                        if (!delay_mode) begin
                            // Manual: ±10ms
                            if (bu_p && delay_ms < 10'd660)
                                delay_ms <= delay_ms + 10'd10;
                            if (bd_p && delay_ms > 10'd30)
                                delay_ms <= delay_ms - 10'd10;
                        end
                        // Tap: handled by tap_done above
                    end
                    default: ;
                endcase
            end
        end
    end

endmodule

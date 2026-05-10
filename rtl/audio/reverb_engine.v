`timescale 1ns / 1ps
// Schroeder reverb: 4 comb + 2 allpass. Delay lines as BRAM (read+write in same always).

module reverb_engine(
    input  wire               clk,
    input  wire               rst,
    input  wire               sample_valid,
    input  wire signed [23:0] sample_in,
    input  wire [3:0]         mix_level,
    output reg  signed [23:0] sample_out
);

    // Tuned Schroeder delay lengths (samples @ 48 kHz)
    localparam C0_LEN = 1557;
    localparam C1_LEN = 1617;
    localparam C2_LEN = 1491;
    localparam C3_LEN = 1699;
    localparam A0_LEN = 225;
    localparam A1_LEN = 556;

    reg [10:0] comb_ptr;
    reg [9:0]  ap0_ptr, ap1_ptr;

    wire [10:0] c0_rd = comb_ptr - C0_LEN[10:0];
    wire [10:0] c1_rd = comb_ptr - C1_LEN[10:0];
    wire [10:0] c2_rd = comb_ptr - C2_LEN[10:0];
    wire [10:0] c3_rd = comb_ptr - C3_LEN[10:0];
    wire [9:0]  a0_rd = ap0_ptr  - A0_LEN[9:0];
    wire [9:0]  a1_rd = ap1_ptr  - A1_LEN[9:0];

    reg [1:0] phase;
    wire wr_en = (phase == 2'd2);

    reg signed [23:0] c0_wd, c1_wd, c2_wd, c3_wd;
    reg signed [23:0] a0_wd, a1_wd;

    reg signed [23:0] c0_out, c1_out, c2_out, c3_out;
    reg signed [23:0] a0_out, a1_out;

    (* ram_style = "block" *) reg [23:0] comb0_mem [0:2047];
    always @(posedge clk) begin
        if (wr_en) comb0_mem[comb_ptr] <= c0_wd;
        c0_out <= $signed(comb0_mem[c0_rd]);
    end

    (* ram_style = "block" *) reg [23:0] comb1_mem [0:2047];
    always @(posedge clk) begin
        if (wr_en) comb1_mem[comb_ptr] <= c1_wd;
        c1_out <= $signed(comb1_mem[c1_rd]);
    end

    (* ram_style = "block" *) reg [23:0] comb2_mem [0:2047];
    always @(posedge clk) begin
        if (wr_en) comb2_mem[comb_ptr] <= c2_wd;
        c2_out <= $signed(comb2_mem[c2_rd]);
    end

    (* ram_style = "block" *) reg [23:0] comb3_mem [0:2047];
    always @(posedge clk) begin
        if (wr_en) comb3_mem[comb_ptr] <= c3_wd;
        c3_out <= $signed(comb3_mem[c3_rd]);
    end

    (* ram_style = "block" *) reg [23:0] ap0_mem [0:1023];
    always @(posedge clk) begin
        if (wr_en) ap0_mem[ap0_ptr] <= a0_wd;
        a0_out <= $signed(ap0_mem[a0_rd]);
    end

    (* ram_style = "block" *) reg [23:0] ap1_mem [0:1023];
    always @(posedge clk) begin
        if (wr_en) ap1_mem[ap1_ptr] <= a1_wd;
        a1_out <= $signed(ap1_mem[a1_rd]);
    end

    function signed [23:0] sat24;
        input signed [31:0] v;
        begin
            if (v > 32'sd8388607)       sat24 = 24'sh7FFFFF;
            else if (v < -32'sd8388608) sat24 = 24'sh800000;
            else                        sat24 = v[23:0];
        end
    endfunction

    reg signed [31:0] in_ext;
    reg signed [31:0] gc0, gc1, gc2, gc3;
    reg signed [31:0] comb_sum, ap0_in_w;
    reg signed [31:0] gap0_in, ap0_v_w, gap0_v;
    reg signed [31:0] gap1_in, ap1_v_w, gap1_v;
    reg signed [31:0] mix_out;
    reg signed [23:0] wet_c;

    reg signed [31:0] e_c0, e_c1, e_c2, e_c3;
    reg signed [31:0] e_a0, e_a1;

    reg signed [23:0] in_hold;

    always @(*) begin
        in_ext = {{8{in_hold[23]}}, in_hold};

        e_c0 = {{8{c0_out[23]}}, c0_out};
        e_c1 = {{8{c1_out[23]}}, c1_out};
        e_c2 = {{8{c2_out[23]}}, c2_out};
        e_c3 = {{8{c3_out[23]}}, c3_out};
        e_a0 = {{8{a0_out[23]}}, a0_out};
        e_a1 = {{8{a1_out[23]}}, a1_out};

        // g_comb ~= 0.844 = x - x/4 - x/32
        gc0 = e_c0 - (e_c0 >>> 2) - (e_c0 >>> 5);
        gc1 = e_c1 - (e_c1 >>> 2) - (e_c1 >>> 5);
        gc2 = e_c2 - (e_c2 >>> 2) - (e_c2 >>> 5);
        gc3 = e_c3 - (e_c3 >>> 2) - (e_c3 >>> 5);

        c0_wd = sat24(in_ext + gc0);
        c1_wd = sat24(in_ext + gc1);
        c2_wd = sat24(in_ext + gc2);
        c3_wd = sat24(in_ext + gc3);

        comb_sum = e_c0 + e_c1 + e_c2 + e_c3;
        ap0_in_w = comb_sum >>> 2;

        // g_ap ~= 0.6875 = x/2 + x/8 + x/16
        gap0_in  = (ap0_in_w >>> 1) + (ap0_in_w >>> 3) + (ap0_in_w >>> 4);
        ap0_v_w  = e_a0 + gap0_in;
        gap0_v   = (ap0_v_w >>> 1) + (ap0_v_w >>> 3) + (ap0_v_w >>> 4);
        a0_wd    = sat24(ap0_in_w - gap0_v);

        gap1_in  = (ap0_v_w >>> 1) + (ap0_v_w >>> 3) + (ap0_v_w >>> 4);
        ap1_v_w  = e_a1 + gap1_in;
        gap1_v   = (ap1_v_w >>> 1) + (ap1_v_w >>> 3) + (ap1_v_w >>> 4);
        a1_wd    = sat24(ap0_v_w - gap1_v);

        wet_c    = sat24(ap1_v_w);

        // out = dry*(16-mix)/16 + wet*mix/16
        mix_out  = (in_ext                  * $signed({1'b0, 5'd16 - {1'b0, mix_level}}))
                 + ({{8{wet_c[23]}}, wet_c} * $signed({1'b0, 1'b0, mix_level}));
    end

    // 3-phase: idle -> BRAM read -> compute+write
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            comb_ptr   <= 11'd0;
            ap0_ptr    <= 10'd0;
            ap1_ptr    <= 10'd0;
            phase      <= 2'd0;
            in_hold    <= 24'sd0;
            sample_out <= 24'sd0;
        end else begin
            case (phase)
                2'd0: begin
                    if (sample_valid) begin
                        in_hold <= sample_in;
                        phase   <= 2'd1;
                    end
                end

                2'd1: begin
                    phase <= 2'd2;
                end

                2'd2: begin
                    sample_out <= sat24(mix_out >>> 4);

                    comb_ptr <= comb_ptr + 11'd1;
                    ap0_ptr  <= ap0_ptr  + 10'd1;
                    ap1_ptr  <= ap1_ptr  + 10'd1;

                    phase <= 2'd0;
                end

                default: phase <= 2'd0;
            endcase
        end
    end

endmodule
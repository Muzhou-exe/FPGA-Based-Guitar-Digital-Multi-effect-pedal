`timescale 1ns / 1ps
//
// ps2_mouse.v — PS/2 mouse controller for Basys3 USB-HID port
//
// Single always block. Sends 0xF4 (enable reporting) on reset,
// then receives 3-byte movement packets.
// Outputs absolute cursor position (clamped to 640×480) and buttons.
//

module ps2_mouse(
    input  wire        clk,        // 100 MHz
    input  wire        rst,

    // PS/2 bidirectional bus (directly from FPGA pins)
    inout  wire        ps2_clk,
    inout  wire        ps2_data,

    // Cursor output
    output reg  [9:0]  cursor_x,   // 0..639
    output reg  [9:0]  cursor_y,   // 0..479
    output reg         left_btn,
    output reg         right_btn,
    output reg         mid_btn
);

    // ================================================================
    // Tristate control
    // ================================================================
    reg pull_clk_lo;
    reg pull_data_lo;

    assign ps2_clk  = pull_clk_lo  ? 1'b0 : 1'bz;
    assign ps2_data = pull_data_lo ? 1'b0 : 1'bz;

    // ================================================================
    // 3-FF synchronizer + edge detect
    // ================================================================
    reg [2:0] clk_sr;
    reg [1:0] dat_sr;

    always @(posedge clk) begin
        clk_sr <= {clk_sr[1:0], ps2_clk};
        dat_sr <= {dat_sr[0], ps2_data};
    end

    wire ps2c = clk_sr[2];
    wire ps2d = dat_sr[1];
    wire fall = clk_sr[2] & ~clk_sr[1]; // falling edge of PS/2 CLK

    // ================================================================
    // FSM
    // ================================================================
    localparam [3:0]
        S_INIT_WAIT  = 0,  // 500ms post-reset wait
        S_TX_INHIBIT = 1,  // pull CLK LOW 120us
        S_TX_STARTB  = 2,  // pull DATA LOW, release CLK, wait 1st fall
        S_TX_BITS    = 3,  // clock out 8 data + parity on falling edges
        S_TX_STOP    = 4,  // release DATA (stop=1), wait fall
        S_TX_ACK     = 5,  // wait ACK from device
        S_RX_IDLE    = 6,  // normal receive mode
        S_RX_BITS    = 7;  // receiving 11-bit frame

    reg [3:0]  state;
    reg [24:0] timer;       // general-purpose timer
    reg [3:0]  bit_cnt;     // bit counter for TX/RX
    reg [10:0] shift_reg;   // TX: {stop,parity,data} / RX: incoming frame
    reg [7:0]  tx_data_reg; // byte to transmit

    // RX packet assembly
    reg [1:0]  pkt_cnt;     // which of 3 bytes
    reg [7:0]  pkt0, pkt1, pkt2;

    // Helpers
    wire [7:0] rx_byte  = shift_reg[8:1]; // received byte from 11-bit frame
    wire       tx_parity = ~(^tx_data_reg); // odd parity

    // ================================================================
    // Single always block
    // ================================================================
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state        <= S_INIT_WAIT;
            timer        <= 25'd50_000_000; // 500ms
            bit_cnt      <= 4'd0;
            shift_reg    <= 11'd0;
            tx_data_reg  <= 8'hF4;
            pull_clk_lo  <= 1'b0;
            pull_data_lo <= 1'b0;
            pkt_cnt      <= 2'd0;
            pkt0         <= 8'd0;
            pkt1         <= 8'd0;
            pkt2         <= 8'd0;
            cursor_x     <= 10'd320;
            cursor_y     <= 10'd240;
            left_btn     <= 1'b0;
            right_btn    <= 1'b0;
            mid_btn      <= 1'b0;
        end else begin

            case (state)
                // ---- Wait after reset for mouse to power up ----
                S_INIT_WAIT: begin
                    pull_clk_lo  <= 1'b0;
                    pull_data_lo <= 1'b0;
                    if (timer == 0) begin
                        timer <= 25'd12_000; // 120us inhibit
                        state <= S_TX_INHIBIT;
                    end else begin
                        timer <= timer - 25'd1;
                    end
                end

                // ---- Pull CLK LOW for >100us (request-to-send) ----
                S_TX_INHIBIT: begin
                    pull_clk_lo <= 1'b1;
                    pull_data_lo <= 1'b0;
                    if (timer == 0) begin
                        // Now pull DATA LOW (start bit) and release CLK
                        pull_data_lo <= 1'b1; // DATA = 0
                        pull_clk_lo  <= 1'b0; // release CLK
                        // Prepare shift register: {parity, data[7:0]} (9 bits to send after start)
                        shift_reg <= {2'b0, tx_parity, tx_data_reg};
                        bit_cnt   <= 4'd0;
                        state     <= S_TX_STARTB;
                    end else begin
                        timer <= timer - 25'd1;
                    end
                end

                // ---- Wait for 1st falling edge (device reads start bit) ----
                S_TX_STARTB: begin
                    if (fall) begin
                        // Device read start bit. Now put first data bit.
                        pull_data_lo <= ~shift_reg[0]; // 0→pull low, 1→release
                        shift_reg    <= {1'b0, shift_reg[10:1]};
                        bit_cnt      <= 4'd1;
                        state        <= S_TX_BITS;
                    end
                end

                // ---- Clock out data[0..7] + parity on falling edges ----
                S_TX_BITS: begin
                    if (fall) begin
                        if (bit_cnt == 4'd9) begin
                            // All 9 bits (8 data + parity) clocked. Release DATA for stop bit.
                            pull_data_lo <= 1'b0;
                            state        <= S_TX_STOP;
                        end else begin
                            pull_data_lo <= ~shift_reg[0];
                            shift_reg    <= {1'b0, shift_reg[10:1]};
                            bit_cnt      <= bit_cnt + 4'd1;
                        end
                    end
                end

                // ---- Wait for device to read stop bit ----
                S_TX_STOP: begin
                    if (fall) begin
                        state <= S_TX_ACK;
                    end
                end

                // ---- Wait for ACK (device pulls DATA low) ----
                S_TX_ACK: begin
                    if (fall) begin
                        // ACK done, go to normal receive mode
                        pull_clk_lo  <= 1'b0;
                        pull_data_lo <= 1'b0;
                        pkt_cnt      <= 2'd0;
                        state        <= S_RX_IDLE;
                    end
                end

                // ---- Idle: wait for start bit (DATA=0 on falling edge) ----
                S_RX_IDLE: begin
                    pull_clk_lo  <= 1'b0;
                    pull_data_lo <= 1'b0;
                    if (fall && !ps2d) begin
                        // Start bit received
                        shift_reg <= 11'd0;
                        bit_cnt   <= 4'd0;
                        state     <= S_RX_BITS;
                    end
                end

                // ---- Receive remaining 10 bits (8 data + parity + stop) ----
                S_RX_BITS: begin
                    if (fall) begin
                        shift_reg <= {ps2d, shift_reg[10:1]};
                        if (bit_cnt == 4'd9) begin
                            // 10 bits received (8 data + parity + stop)
                            // rx_byte will be valid next cycle from shift_reg
                            state <= S_RX_IDLE;

                            // --- Packet assembly ---
                            // Use the byte being assembled now:
                            // After this shift, shift_reg[8:1] = data byte
                            // But non-blocking means we use a temp:
                            begin : rx_packet
                                reg [7:0] rbyte;
                                rbyte = {ps2d, shift_reg[10:2]}; // final 8 data bits

                                case (pkt_cnt)
                                    2'd0: begin
                                        if (rbyte[3]) begin // sync bit check
                                            pkt0    <= rbyte;
                                            pkt_cnt <= 2'd1;
                                        end
                                    end
                                    2'd1: begin
                                        pkt1    <= rbyte;
                                        pkt_cnt <= 2'd2;
                                    end
                                    2'd2: begin
                                        pkt2    <= rbyte;
                                        pkt_cnt <= 2'd0;

                                        // Apply movement
                                        begin : move
                                            reg signed [9:0] dx, dy;
                                            reg signed [10:0] nx, ny;

                                            dx = pkt0[4] ? {2'b11, pkt1} : {2'b00, pkt1};
                                            dy = pkt0[5] ? {2'b11, rbyte} : {2'b00, rbyte};

                                            nx = $signed({1'b0, cursor_x}) + $signed(dx);
                                            ny = $signed({1'b0, cursor_y}) - $signed(dy);

                                            if (nx < 0)        cursor_x <= 10'd0;
                                            else if (nx > 639) cursor_x <= 10'd639;
                                            else                cursor_x <= nx[9:0];

                                            if (ny < 0)        cursor_y <= 10'd0;
                                            else if (ny > 479) cursor_y <= 10'd479;
                                            else                cursor_y <= ny[9:0];
                                        end

                                        left_btn  <= pkt0[0];
                                        right_btn <= pkt0[1];
                                        mid_btn   <= pkt0[2];
                                    end
                                endcase
                            end
                        end else begin
                            bit_cnt <= bit_cnt + 4'd1;
                        end
                    end
                end

                default: state <= S_INIT_WAIT;
            endcase
        end
    end

endmodule

`timescale 1ns / 1ps

module output_gain(
    input  wire signed [23:0] sample_in,
    input  wire [2:0]         volume_level,
    output reg  signed [23:0] sample_out
);

    reg signed [31:0] in_ext;
    reg signed [31:0] scaled;

    always @(*) begin
        in_ext = {{8{sample_in[23]}}, sample_in};

        case (volume_level)
            3'd0: scaled = 32'sd0;                            // Mute
            3'd1: scaled = in_ext <<< 1;                      // 2x
            3'd2: scaled = (in_ext <<< 1) + in_ext;          // 3x
            3'd3: scaled = in_ext <<< 2;                      // 4x
            3'd4: scaled = (in_ext <<< 2) + (in_ext <<< 1);  // 6x  (default)
            3'd5: scaled = in_ext <<< 3;                      // 8x
            3'd6: scaled = (in_ext <<< 3) + (in_ext <<< 2);  // 12x
            3'd7: scaled = in_ext <<< 4;                      // 16x
            default: scaled = in_ext;
        endcase

        if (scaled > 32'sd8388607)
            sample_out = 24'sh7FFFFF;
        else if (scaled < -32'sd8388608)
            sample_out = 24'sh800000;
        else
            sample_out = scaled[23:0];
    end

endmodule

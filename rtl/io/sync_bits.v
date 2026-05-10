`timescale 1ns / 1ps

module sync_bits #(
    parameter WIDTH = 1
)(
    input  wire             clk,
    input  wire             rst,
    input  wire [WIDTH-1:0] din,
    output reg  [WIDTH-1:0] dout
);

    reg [WIDTH-1:0] sync1;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            sync1 <= {WIDTH{1'b0}};
            dout  <= {WIDTH{1'b0}};
        end else begin
            sync1 <= din;
            dout  <= sync1;
        end
    end

endmodule
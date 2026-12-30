`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 27.12.2026 21:39:03
// Design Name: 
// Module Name: ALU
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


module ALU(
    input wire [31:0] a, b, 
    input wire [3:0] op,
    output reg [31:0] result
    );
    
    localparam [3:0] ALU_ADD = 4'd0;
    localparam [3:0] ALU_SUB = 4'd1;
    localparam [3:0] ALU_AND = 4'd2;
    localparam [3:0] ALU_OR = 4'd3;
    localparam [3:0] ALU_XOR = 4'd4;
    localparam [3:0] ALU_SLT = 4'd5;        // Set Less than (signed): if a<b then output is 1 if not then 0
    localparam [3:0] ALU_SLTU = 4'd6;       // Set Less than Unsigned: 
    localparam [3:0] ALU_SLL = 4'd7;        // Shift left logical: Left shift "a" by the amount of "b[4:0]"
    localparam [3:0] ALU_SRL = 4'd8;        // Shift right logical: Right shift "a" by the amount of "b[4:0]" and fill MSB by 0's
    localparam [3:0] ALU_SRA = 4'd9;        // Shift Right Artihmetic: Right shift "a" by the amount of "b[4:0] and fill MSB by signed bits
    
    always @(*) begin
        case(op) 
            ALU_ADD: result = a + b;   
            ALU_SUB: result = a - b;   
            ALU_AND: result = a & b;   
            ALU_OR: result = a | b;
            ALU_XOR: result = a ^ b;
            ALU_SLT: result = ($signed(a) < $signed(b)) ? 32'd1: 32'd0;   
            ALU_SLTU: result = (a < b) ? 32'd1: 32'd0;   
            ALU_SLL: result = a << b[4:0];   
            ALU_SRL: result = a >> b[4:0];
            ALU_SRA: result = $signed(a) >>> b[4:0];
            default: result = 32'd0;
        endcase
    end
endmodule

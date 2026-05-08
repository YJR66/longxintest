`include "mycpu.h"

module multiplier(
    input  wire [31:0] mul_src1,   // 操作数 1
    input  wire [31:0] mul_src2,   // 操作数 2
    input  wire        is_signed,  // 是否为有符号乘法
    output wire [63:0] mul_res     // 64位乘法结果
);

    // 如果是有符号乘法，取最高位作为符号位进行扩展；如果是无符号，高位补0
    wire signed [32:0] a = {is_signed & mul_src1[31], mul_src1};
    wire signed [32:0] b = {is_signed & mul_src2[31], mul_src2};
    
    assign mul_res = a * b;

endmodule
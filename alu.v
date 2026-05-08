`include "mycpu.h"

module alu(
    input  wire [18:0] alu_op,   
    input  wire [31:0] alu_src1,
    input  wire [31:0] alu_src2,
    output wire [31:0] alu_result
);

    wire op_add   = alu_op[ 0];
    wire op_sub   = alu_op[ 1];
    wire op_slt   = alu_op[ 2];
    wire op_sltu  = alu_op[ 3];
    wire op_and   = alu_op[ 4];
    wire op_nor   = alu_op[ 5];
    wire op_or    = alu_op[ 6];
    wire op_xor   = alu_op[ 7];
    wire op_sll   = alu_op[ 8];
    wire op_srl   = alu_op[ 9];
    wire op_sra   = alu_op[10];
    wire op_lui   = alu_op[11];
    wire op_mul   = alu_op[12];
    wire op_mulh  = alu_op[13];
    wire op_mulhu = alu_op[14];
    wire op_div   = alu_op[15];
    wire op_mod   = alu_op[16];
    wire op_divu  = alu_op[17];
    wire op_modu  = alu_op[18];

    // 1. 基础算术
    wire [31:0] add_sub_result = alu_src1 + (op_sub ? ~alu_src2 : alu_src2) + (op_sub ? 1'b1 : 1'b0);
    wire [31:0] slt_result  = $signed(alu_src1) < $signed(alu_src2) ? 32'b1 : 32'b0;
    wire [31:0] sltu_result = alu_src1 < alu_src2 ? 32'b1 : 32'b0;

    // 2. 逻辑与移位
    wire [31:0] and_result = alu_src1 & alu_src2;
    wire [31:0] or_result  = alu_src1 | alu_src2;
    wire [31:0] nor_result = ~or_result;
    wire [31:0] xor_result = alu_src1 ^ alu_src2;
    wire [31:0] sll_result = alu_src1 << alu_src2[4:0];
    wire [31:0] srl_result = alu_src1 >> alu_src2[4:0];
    wire [31:0] sra_result = $signed(alu_src1) >>> alu_src2[4:0];

    // 3. 乘法核心
    wire [63:0] signed_prod   = $signed(alu_src1) * $signed(alu_src2);
    wire [63:0] unsigned_prod = alu_src1 * alu_src2;
    wire [31:0] mul_result    = signed_prod[31:0];
    wire [31:0] mulh_result   = signed_prod[63:32];
    wire [31:0] mulhu_result  = unsigned_prod[63:32];

    // 4. 使用 always 块隔离类型推导，防止 ?: 带来的隐式无符号转换
    reg [31:0] div_result;
    reg [31:0] mod_result;
    reg [31:0] divu_result;
    reg [31:0] modu_result;
    
    always @(*) begin
        if (alu_src2 == 32'b0) begin
            div_result  = 32'b0;
            mod_result  = 32'b0;
            divu_result = 32'b0;
            modu_result = 32'b0;
        end else begin
            div_result  = $signed(alu_src1) / $signed(alu_src2);
            mod_result  = $signed(alu_src1) % $signed(alu_src2);
            divu_result = alu_src1 / alu_src2;
            modu_result = alu_src1 % alu_src2;
        end
    end

    // 5. 结果选择
    assign alu_result = 
        ({32{op_add | op_sub}} & add_sub_result) |
        ({32{op_slt         }} & slt_result)     |
        ({32{op_sltu        }} & sltu_result)    |
        ({32{op_and         }} & and_result)     |
        ({32{op_nor         }} & nor_result)     |
        ({32{op_or          }} & or_result)      |
        ({32{op_xor         }} & xor_result)     |
        ({32{op_sll         }} & sll_result)     |
        ({32{op_srl         }} & srl_result)     |
        ({32{op_sra         }} & sra_result)     |
        ({32{op_lui         }} & alu_src2)       |
        ({32{op_mul         }} & mul_result)     |
        ({32{op_mulh        }} & mulh_result)    |
        ({32{op_mulhu       }} & mulhu_result)   |
        ({32{op_div         }} & div_result)     |
        ({32{op_mod         }} & mod_result)     |
        ({32{op_divu        }} & divu_result)    |
        ({32{op_modu        }} & modu_result);

endmodule
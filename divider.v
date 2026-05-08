`include "mycpu.h"

module divider(
    input  wire        clk,
    input  wire        resetn,
    
    input  wire        div_start,    // 收到开始除法运算的脉冲
    input  wire        is_signed,    // 是否为有符号除法
    input  wire [31:0] div_src1,     // 被除数
    input  wire [31:0] div_src2,     // 除数
    
    output wire        div_done,     // 计算完成信号 (通知 EXE 级解除阻塞)
    output wire [31:0] div_quotient, // 商
    output wire [31:0] div_remainder // 余数
);

    reg [5:0]  count;       // 周期计数器 (0~32)
    reg [63:0] dividend;    // 扩大的被除数寄存器
    reg [31:0] divisor;     // 除数寄存器
    
    reg  is_working;        // 状态机：正在计算中
    
    // 处理正负号
    wire op1_sign = is_signed & div_src1[31];
    wire op2_sign = is_signed & div_src2[31];
    wire [31:0] abs_src1 = op1_sign ? (~div_src1 + 1) : div_src1;
    wire [31:0] abs_src2 = op2_sign ? (~div_src2 + 1) : div_src2;
    
    wire quo_sign = op1_sign ^ op2_sign;
    wire rem_sign = op1_sign;

    always @(posedge clk) begin
        if (~resetn) begin
            is_working <= 1'b0;
            count      <= 6'b0;
        end else if (div_start && !is_working) begin
            // 收到请求，初始化数据并开始计算
            is_working <= 1'b1;
            count      <= 6'd32;
            dividend   <= {32'b0, abs_src1};
            divisor    <= abs_src2;
        end else if (is_working) begin
            if (count == 0) begin
                // 计算结束
                is_working <= 1'b0;
            end else begin
                // 核心算法：移位减法
                count <= count - 1;
                if (dividend[62:31] >= divisor) begin
                    // 够减：将被除数的高段减去除数，左移1位，最低位上商为1
                    dividend <= {dividend[62:31] - divisor, dividend[30:0], 1'b1};
                end else begin
                    // 不够减：直接左移1位，最低位上商为0
                    dividend <= {dividend[61:0], 1'b0};
                end
            end
        end
    end

    // 只有当 count 倒数到 0 且还在 working 状态的最后一拍，才输出 done
    assign div_done = is_working && (count == 0);
    
    // 根据符号位恢复最终的商和余数
    assign div_quotient  = quo_sign ? (~dividend[31:0]  + 1) : dividend[31:0];
    assign div_remainder = rem_sign ? (~dividend[63:32] + 1) : dividend[63:32];

endmodule
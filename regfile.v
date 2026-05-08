`include "mycpu.h"

module regfile(
    input  wire        clk,
    // 读端口 1 (给 ALU 操作数 1)
    input  wire [ 4:0] raddr1,
    output wire [31:0] rdata1,
    // 读端口 2 (给 ALU 操作数 2，或 st.w 存内存的数据)
    input  wire [ 4:0] raddr2,
    output wire [31:0] rdata2,
    // 写端口 (来自 WB 阶段)
    input  wire        we,
    input  wire [ 4:0] waddr,
    input  wire [31:0] wdata
);

    // 定义 32 个 32 位的寄存器数组
    reg [31:0] rf[31:0];

    // 同步写操作 (在时钟上升沿写入)
    always @(posedge clk) begin
        // $r0 恒为 0，不能被修改
        if (we && waddr != 5'd0) begin
            rf[waddr] <= wdata;
        end
    end


    assign rdata1 = (raddr1 == 5'd0) ? 32'd0 : 
                    ((raddr1 == waddr) && we) ? wdata : rf[raddr1];
                    
    assign rdata2 = (raddr2 == 5'd0) ? 32'd0 : 
                    ((raddr2 == waddr) && we) ? wdata : rf[raddr2];

endmodule
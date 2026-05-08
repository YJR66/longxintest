`include "mycpu.h"

module WB_stage(
    input clk, input resetn,
    output ws_allowin, input ms_to_ws_valid, input [`MEM_TO_WB_WD-1:0] ms_to_ws_bus,
    output ws_to_rf_we, output [ 4:0] ws_to_rf_dest, output [31:0] ws_to_rf_data,
    output wb_ex, output [31:0] wb_ex_entry, output wb_ertn, output [31:0] wb_era,
    output [31:0] debug_wb_pc, output [ 3:0] debug_wb_rf_we, output [ 4:0] debug_wb_rf_wnum, output [31:0] debug_wb_rf_wdata
);
    reg ws_valid;
    reg ws_csr_re, ws_ex, ws_ertn, ws_csr_we, ws_grp_we;
    reg [5:0] ws_ecode; reg [13:0] ws_csr_num; reg [31:0] ws_csr_wmask, ws_csr_wvalue, ws_final_result, ws_pc;
    reg [4:0] ws_dest;

    assign ws_allowin = !ws_valid || 1'b1;

    always @(posedge clk) begin
        if (~resetn) ws_valid <= 1'b0;
        // 这里没有wb_ex 而清零 ws_valid。发生异常的这拍，需要传递给 CSR 去处理。
        else if (ws_allowin) ws_valid <= ms_to_ws_valid;
        
        if (ms_to_ws_valid && ws_allowin) begin
            {ws_csr_re, ws_ex, ws_ecode, ws_ertn, ws_csr_we, ws_csr_num, ws_csr_wmask, ws_csr_wvalue, 
             ws_grp_we, ws_dest, ws_final_result, ws_pc} <= ms_to_ws_bus; 
        end
    end

    wire has_int;
    
    // 分离"指令导致的异常"和"外部硬件中断"
    // 指令异常（syscall, 越界等）：当前指令有罪，废除其写回，记录其PC。
    wire ws_inst_ex = ws_valid && ws_ex; 
    
    // 外部中断
    wire ws_timer_int = ws_valid && has_int;

    wire wb_ex_real = ws_inst_ex || ws_timer_int;
    
    // 刷新流水线前端
    assign wb_ex    = wb_ex_real;
    assign wb_ertn  = ws_valid && ws_ertn;

    // 错误码选择：如果是外部中断，覆盖掉原来的错误码
    wire [5:0] wb_ecode_real = ws_timer_int ? 6'h00 : ws_ecode;

    wire [31:0] csr_rvalue;

    csr u_csr(
        .clk        (clk),
        .resetn     (resetn),
        .csr_raddr  (ws_csr_num),
        .csr_rdata  (csr_rvalue),
        // 发生异常时，阻止普通的 csrwr 执行
        .csr_we     (ws_valid && ws_csr_we && !wb_ex_real),
        .csr_waddr  (ws_csr_num),
        .csr_wmask  (ws_csr_wmask),
        .csr_wdata  (ws_csr_wvalue),
        .wb_ex      (wb_ex_real),
        .wb_ecode   (wb_ecode_real),
        .wb_esubcode(9'b0),        
        // 不管是 syscall 还是定时器断点，都是记录当前 WB 级的 PC，从这里恢复
        .wb_pc      (ws_pc),       
        .wb_ertn    (wb_ertn),
        .has_int    (has_int),     
        .ex_entry   (wb_ex_entry),
        .era_data   (wb_era)
    );

    wire [31:0] final_rf_wdata = ws_csr_re ? csr_rvalue : ws_final_result;

    // 写寄存器使能
    // 如果是指令本身的异常，不能写回。
    wire ws_cancel_rf_we = ws_inst_ex; 
    
    assign ws_to_rf_we   = ws_valid && ws_grp_we && !ws_cancel_rf_we;
    assign ws_to_rf_dest = ws_dest;
    assign ws_to_rf_data = final_rf_wdata;

    assign debug_wb_pc       = ws_pc;
    assign debug_wb_rf_we    = {4{ws_to_rf_we}};
    assign debug_wb_rf_wnum  = ws_dest;
    assign debug_wb_rf_wdata = final_rf_wdata;

endmodule
`include "mycpu.h"

module EXE_stage(
    input clk, input resetn,
    input ms_allowin, output es_allowin, input ds_to_es_valid, input [`ID_TO_EXE_WD-1:0] ds_to_es_bus,
    output es_to_ms_valid, output [`EXE_TO_MEM_WD-1:0] es_to_ms_bus,
    output [`FORWARD_WD-1:0] es_forward_bus, 
    output data_sram_en, output [3:0] data_sram_we, output [31:0] data_sram_addr, output [31:0] data_sram_wdata,
    input wb_ex,
    input ms_ex_to_es // 接收前方警报
);
    reg es_valid;
    reg es_csr_re, es_ex, es_ertn, es_csr_we, es_res_from_mem, es_grp_we, es_mem_we;
    reg [5:0] es_ecode; reg [13:0] es_csr_num; reg [31:0] es_csr_wmask, es_csr_wvalue, es_alu_src1, es_alu_src2, es_rk_value, es_pc;
    reg [18:0] es_alu_op; 
    reg [4:0] es_dest;
    reg [6:0] es_ls_op; 

    wire es_ready_go = 1'b1; 
    assign es_allowin = !es_valid || es_ready_go && ms_allowin || wb_ex;
    assign es_to_ms_valid = es_valid && es_ready_go && !wb_ex;

    always @(posedge clk) begin
        if (~resetn || wb_ex) es_valid <= 1'b0;
        else if (es_allowin) es_valid <= ds_to_es_valid;
        if (ds_to_es_valid && es_allowin) begin
            {es_csr_re, es_ex, es_ecode, es_ertn, es_csr_we, es_csr_num, es_csr_wmask, es_csr_wvalue,
             es_alu_op, es_res_from_mem, es_grp_we, es_mem_we, es_dest, es_alu_src1, es_alu_src2, es_rk_value, es_pc, es_ls_op} <= ds_to_es_bus;
        end
    end

    wire [31:0] es_alu_result;
    alu u_alu(.alu_op(es_alu_op), .alu_src1(es_alu_src1), .alu_src2(es_alu_src2), .alu_result(es_alu_result));

    wire es_fwd_valid = es_valid && es_grp_we;
    assign es_forward_bus = {es_res_from_mem, es_csr_re, es_fwd_valid, es_dest, es_alu_result};

    wire op_st_b = es_ls_op[2], op_st_h = es_ls_op[1], op_st_w = es_ls_op[0];
    wire [1:0] vaddr = es_alu_result[1:0];

    wire [3:0] we_byte = (vaddr == 2'b00) ? 4'b0001 : (vaddr == 2'b01) ? 4'b0010 : (vaddr == 2'b10) ? 4'b0100 : 4'b1000;
    wire [3:0] we_half = (vaddr == 2'b00) ? 4'b0011 : 4'b1100;
    wire [3:0] we_word = 4'b1111;
    wire [3:0] final_we = op_st_b ? we_byte : op_st_h ? we_half : we_word;

    // 当前指令有异常，MEM 级有异常，WB 级有异常，全部断写使能
    wire es_cancel = wb_ex || (es_valid && es_ex) || ms_ex_to_es;

    assign data_sram_en    = es_valid && (es_res_from_mem || es_mem_we) && !es_cancel;
    assign data_sram_we    = {4{es_valid && es_mem_we && !es_cancel}} & final_we;
    assign data_sram_addr  = es_alu_result;
    
    assign data_sram_wdata = op_st_b ? {4{es_rk_value[7:0]}} :
                             op_st_h ? {2{es_rk_value[15:0]}} :
                             es_rk_value;

    assign es_to_ms_bus = {
        es_csr_re, es_ex, es_ecode, es_ertn, es_csr_we, es_csr_num, es_csr_wmask, es_csr_wvalue,
        es_res_from_mem, es_grp_we, es_mem_we, es_dest, es_alu_result, es_rk_value, es_pc,
        es_ls_op 
    }; 
endmodule
`include "mycpu.h"

module MEM_stage(
    input clk, input resetn,
    input ws_allowin, output ms_allowin, input es_to_ms_valid, input [`EXE_TO_MEM_WD-1:0] es_to_ms_bus,
    output ms_to_ws_valid, output [`MEM_TO_WB_WD-1:0] ms_to_ws_bus,
    output [`FORWARD_WD-1:0] ms_forward_bus, input [31:0] data_sram_rdata, input wb_ex,
    output ms_ex_to_es // 向后方 EXE 级发送异常警报
);
    reg ms_valid;
    reg ms_csr_re, ms_ex, ms_ertn, ms_csr_we, ms_res_from_mem, ms_grp_we, ms_mem_we;
    reg [5:0] ms_ecode; reg [13:0] ms_csr_num; reg [31:0] ms_csr_wmask, ms_csr_wvalue, ms_alu_result, ms_rk_value, ms_pc;
    reg [4:0] ms_dest;
    reg [6:0] ms_ls_op; 

    wire ms_ready_go = 1'b1;
    assign ms_allowin = !ms_valid || ms_ready_go && ws_allowin || wb_ex;
    assign ms_to_ws_valid = ms_valid && ms_ready_go && !wb_ex;

    // 如果当前 MEM 级有异常，告诉 EXE 级！
    assign ms_ex_to_es = ms_valid && ms_ex;

    always @(posedge clk) begin
        if (~resetn || wb_ex) ms_valid <= 1'b0;
        else if (ms_allowin) ms_valid <= es_to_ms_valid;
        if (es_to_ms_valid && ms_allowin) begin
            {ms_csr_re, ms_ex, ms_ecode, ms_ertn, ms_csr_we, ms_csr_num, ms_csr_wmask, ms_csr_wvalue,
             ms_res_from_mem, ms_grp_we, ms_mem_we, ms_dest, ms_alu_result, ms_rk_value, ms_pc, ms_ls_op} <= es_to_ms_bus;
        end
    end

    wire op_ld_b = ms_ls_op[6], op_ld_h = ms_ls_op[5], op_ld_bu = ms_ls_op[4], op_ld_hu = ms_ls_op[3];
    wire [1:0] vaddr = ms_alu_result[1:0];
    
    wire [7:0] b_data = (vaddr==2'b00) ? data_sram_rdata[ 7: 0] :
                        (vaddr==2'b01) ? data_sram_rdata[15: 8] :
                        (vaddr==2'b10) ? data_sram_rdata[23:16] : data_sram_rdata[31:24];
                        
    wire [15:0] h_data = (vaddr==2'b00) ? data_sram_rdata[15: 0] : data_sram_rdata[31:16];

    wire [31:0] mem_result = 
        op_ld_b  ? {{24{b_data[7]}}, b_data} :
        op_ld_bu ? {24'b0, b_data} :
        op_ld_h  ? {{16{h_data[15]}}, h_data} :
        op_ld_hu ? {16'b0, h_data} :
        data_sram_rdata;

    // 确保 ms_final_result
    wire [31:0] ms_final_result = ms_res_from_mem ? mem_result : ms_alu_result;
    
    assign ms_forward_bus = {ms_csr_re, (ms_valid && ms_grp_we), ms_dest, ms_final_result};

    assign ms_to_ws_bus = {
        ms_csr_re, ms_ex, ms_ecode, ms_ertn, ms_csr_we, ms_csr_num, ms_csr_wmask, ms_csr_wvalue, 
        ms_grp_we, ms_dest, ms_final_result, ms_pc
    }; 
endmodule
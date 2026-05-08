`include "mycpu.h"

module ID_stage(
    input clk, input resetn,
    input es_allowin, output ds_allowin, input fs_to_ds_valid, input [`IF_TO_ID_WD-1:0] fs_to_ds_bus,
    output ds_to_es_valid, output [`ID_TO_EXE_WD-1:0] ds_to_es_bus,
    output [33:0] br_bus,
    output [ 4:0] rf_raddr1, input [31:0] rf_rdata1, output [ 4:0] rf_raddr2, input [31:0] rf_rdata2,
    input ws_to_rf_we, input [ 4:0] ws_to_rf_dest, input [31:0] ws_to_rf_data,
    input [`FORWARD_WD-1:0] es_forward_bus, input [`FORWARD_WD-1:0] ms_forward_bus,
    input wb_ex
);

    reg ds_valid; reg [31:0] ds_pc, ds_inst;
    reg ds_pred_taken; reg [31:0] ds_pred_target; // 接收预测信息
    wire ds_ready_go, br_taken;

    assign ds_allowin     = !ds_valid || ds_ready_go && es_allowin || wb_ex;
    assign ds_to_es_valid = ds_valid && ds_ready_go && !wb_ex;

    wire ds_flush_by_br = ds_valid && ds_ready_go && br_taken;

    always @(posedge clk) begin
        if (~resetn || wb_ex) ds_valid <= 1'b0;
        else if (ds_allowin) begin
            if (ds_flush_by_br) ds_valid <= 1'b0;
            else ds_valid <= fs_to_ds_valid;
        end
        if (fs_to_ds_valid && ds_allowin) begin
            {ds_pred_taken, ds_pred_target, ds_pc, ds_inst} <= fs_to_ds_bus;
        end
    end

    wire [ 6:0] op_31_25 = ds_inst[31:25]; wire [ 5:0] op_31_26 = ds_inst[31:26];
    wire [ 3:0] op_25_22 = ds_inst[25:22]; wire [ 1:0] op_21_20 = ds_inst[21:20];
    wire [ 4:0] op_19_15 = ds_inst[19:15]; wire [ 4:0] rj = ds_inst[9:5], rk = ds_inst[14:10], rd = ds_inst[4:0];

    wire inst_add_w  = op_31_26==6'h00 && op_25_22==4'h0 && op_21_20==2'h1 && op_19_15==5'h00;
    wire inst_sub_w  = op_31_26==6'h00 && op_25_22==4'h0 && op_21_20==2'h1 && op_19_15==5'h02;
    wire inst_slt    = op_31_26==6'h00 && op_25_22==4'h0 && op_21_20==2'h1 && op_19_15==5'h04;
    wire inst_sltu   = op_31_26==6'h00 && op_25_22==4'h0 && op_21_20==2'h1 && op_19_15==5'h05;
    wire inst_nor    = op_31_26==6'h00 && op_25_22==4'h0 && op_21_20==2'h1 && op_19_15==5'h08;
    wire inst_and    = op_31_26==6'h00 && op_25_22==4'h0 && op_21_20==2'h1 && op_19_15==5'h09;
    wire inst_or     = op_31_26==6'h00 && op_25_22==4'h0 && op_21_20==2'h1 && op_19_15==5'h0a;
    wire inst_xor    = op_31_26==6'h00 && op_25_22==4'h0 && op_21_20==2'h1 && op_19_15==5'h0b;
    wire inst_sll_w  = op_31_26==6'h00 && op_25_22==4'h0 && op_21_20==2'h1 && op_19_15==5'h0e;
    wire inst_srl_w  = op_31_26==6'h00 && op_25_22==4'h0 && op_21_20==2'h1 && op_19_15==5'h0f;
    wire inst_sra_w  = op_31_26==6'h00 && op_25_22==4'h0 && op_21_20==2'h1 && op_19_15==5'h10;

    wire inst_mul_w   = op_31_26==6'h00 && op_25_22==4'h0 && op_21_20==2'h1 && op_19_15==5'h18;
    wire inst_mulh_w  = op_31_26==6'h00 && op_25_22==4'h0 && op_21_20==2'h1 && op_19_15==5'h19;
    wire inst_mulh_wu = op_31_26==6'h00 && op_25_22==4'h0 && op_21_20==2'h1 && op_19_15==5'h1a;
    wire inst_div_w   = op_31_26==6'h00 && op_25_22==4'h0 && op_21_20==2'h2 && op_19_15==5'h00;
    wire inst_mod_w   = op_31_26==6'h00 && op_25_22==4'h0 && op_21_20==2'h2 && op_19_15==5'h01;
    wire inst_div_wu  = op_31_26==6'h00 && op_25_22==4'h0 && op_21_20==2'h2 && op_19_15==5'h02;
    wire inst_mod_wu  = op_31_26==6'h00 && op_25_22==4'h0 && op_21_20==2'h2 && op_19_15==5'h03;

    wire inst_slli_w = op_31_26==6'h00 && op_25_22==4'h1 && op_21_20==2'h0 && op_19_15==5'h01;
    wire inst_srli_w = op_31_26==6'h00 && op_25_22==4'h1 && op_21_20==2'h0 && op_19_15==5'h09;
    wire inst_srai_w = op_31_26==6'h00 && op_25_22==4'h1 && op_21_20==2'h0 && op_19_15==5'h11;

    wire inst_slti   = op_31_26==6'h00 && op_25_22==4'h8;
    wire inst_sltui  = op_31_26==6'h00 && op_25_22==4'h9;
    wire inst_addi_w = op_31_26==6'h00 && op_25_22==4'ha;
    wire inst_andi   = op_31_26==6'h00 && op_25_22==4'hd;
    wire inst_ori    = op_31_26==6'h00 && op_25_22==4'he;
    wire inst_xori   = op_31_26==6'h00 && op_25_22==4'hf;

    wire inst_lu12i_w= op_31_26==6'h05 && ds_inst[25]==1'b0;
    wire inst_pcaddu12i = op_31_25==7'h0e;

    wire inst_ld_b   = op_31_26==6'h0a && op_25_22==4'h0;
    wire inst_ld_h   = op_31_26==6'h0a && op_25_22==4'h1;
    wire inst_ld_w   = op_31_26==6'h0a && op_25_22==4'h2;
    wire inst_st_b   = op_31_26==6'h0a && op_25_22==4'h4;
    wire inst_st_h   = op_31_26==6'h0a && op_25_22==4'h5;
    wire inst_st_w   = op_31_26==6'h0a && op_25_22==4'h6;
    wire inst_ld_bu  = op_31_26==6'h0a && op_25_22==4'h8;
    wire inst_ld_hu  = op_31_26==6'h0a && op_25_22==4'h9;

    wire inst_jirl   = op_31_26==6'h13;
    wire inst_b      = op_31_26==6'h14;
    wire inst_bl     = op_31_26==6'h15;
    wire inst_beq    = op_31_26==6'h16;
    wire inst_bne    = op_31_26==6'h17;
    wire inst_blt    = op_31_26==6'h18;
    wire inst_bge    = op_31_26==6'h19;
    wire inst_bltu   = op_31_26==6'h1a;
    wire inst_bgeu   = op_31_26==6'h1b;

    wire inst_syscall= op_31_26==6'h00 && op_25_22==4'h0 && op_21_20==2'h2 && op_19_15==5'h16;
    wire inst_break  = op_31_26==6'h00 && op_25_22==4'h0 && op_21_20==2'h2 && op_19_15==5'h14;
    wire inst_csrrd  = op_31_26==6'h01 && ds_inst[25:24]==2'b00 && rj==5'h00;
    wire inst_csrwr  = op_31_26==6'h01 && ds_inst[25:24]==2'b00 && rj==5'h01;
    wire inst_csrxchg= op_31_26==6'h01 && ds_inst[25:24]==2'b00 && ~inst_csrrd && ~inst_csrwr;
    wire inst_ertn   = ds_inst==32'h06483800;

    wire [18:0] alu_op;
    assign alu_op[ 0] = inst_add_w | inst_addi_w | inst_ld_w | inst_ld_b | inst_ld_h | inst_ld_bu | inst_ld_hu | inst_st_w | inst_st_b | inst_st_h | inst_pcaddu12i | inst_bl | inst_jirl;
    assign alu_op[ 1] = inst_sub_w;  assign alu_op[ 2] = inst_slt | inst_slti;
    assign alu_op[ 3] = inst_sltu | inst_sltui; assign alu_op[ 4] = inst_and | inst_andi;
    assign alu_op[ 5] = inst_nor;    assign alu_op[ 6] = inst_or | inst_ori;
    assign alu_op[ 7] = inst_xor | inst_xori; assign alu_op[ 8] = inst_sll_w | inst_slli_w;
    assign alu_op[ 9] = inst_srl_w | inst_srli_w; assign alu_op[10] = inst_sra_w | inst_srai_w;
    assign alu_op[11] = inst_lu12i_w;
    assign alu_op[12] = inst_mul_w;  assign alu_op[13] = inst_mulh_w; assign alu_op[14] = inst_mulh_wu;
    assign alu_op[15] = inst_div_w;  assign alu_op[16] = inst_mod_w;  assign alu_op[17] = inst_div_wu; assign alu_op[18] = inst_mod_wu;

    wire [6:0] ls_op = {inst_ld_b, inst_ld_h, inst_ld_bu, inst_ld_hu, inst_st_b, inst_st_h, inst_st_w};
    wire res_from_mem  = inst_ld_w | inst_ld_b | inst_ld_h | inst_ld_bu | inst_ld_hu;
    wire mem_we        = inst_st_w | inst_st_b | inst_st_h;

    wire grp_we        = inst_add_w|inst_sub_w|inst_addi_w|inst_lu12i_w|inst_ori|inst_andi|inst_xori|inst_pcaddu12i|inst_bl|inst_jirl|inst_csrrd|inst_csrwr|inst_csrxchg|
                         inst_slt|inst_sltu|inst_nor|inst_and|inst_or|inst_xor|inst_sll_w|inst_srl_w|inst_sra_w|inst_slti|inst_sltui|inst_slli_w|inst_srli_w|inst_srai_w|
                         inst_mul_w|inst_mulh_w|inst_mulh_wu|inst_div_w|inst_mod_w|inst_div_wu|inst_mod_wu | res_from_mem;

    wire [4:0] dest    = inst_bl ? 5'd1 : rd;

    wire need_ui5  = inst_slli_w | inst_srli_w | inst_srai_w;
    wire need_si12 = inst_addi_w | inst_ld_w | inst_st_w | inst_ld_b | inst_ld_h | inst_ld_bu | inst_ld_hu | inst_st_b | inst_st_h | inst_slti | inst_sltui;
    wire need_ui12 = inst_ori | inst_andi | inst_xori;
    wire need_si20 = inst_lu12i_w | inst_pcaddu12i;

    wire [31:0] imm = need_ui5  ? {27'b0, rk} :
                      need_si20 ? {ds_inst[24:5], 12'b0} :
                      need_ui12 ? {20'b0, ds_inst[21:10]} :
                      /* si12 */  {{20{ds_inst[21]}}, ds_inst[21:10]};

    wire [31:0] br_offs26 = {{4{ds_inst[9]}}, ds_inst[9:0], ds_inst[25:10], 2'b0};
    wire [31:0] br_offs16 = {{14{ds_inst[25]}}, ds_inst[25:10], 2'b0};

    wire raddr1_valid = !inst_b && !inst_bl && !inst_lu12i_w && !inst_pcaddu12i;
    wire raddr2_valid = inst_add_w|inst_sub_w|inst_beq|inst_bne|mem_we|inst_csrwr|inst_csrxchg|inst_slt|inst_sltu|inst_and|inst_or|inst_nor|inst_xor|inst_sll_w|inst_srl_w|inst_sra_w|inst_blt|inst_bge|inst_bltu|inst_bgeu|
                        inst_mul_w|inst_mulh_w|inst_mulh_wu|inst_div_w|inst_mod_w|inst_div_wu|inst_mod_wu;

    assign rf_raddr1 = rj;
    assign rf_raddr2 = (inst_beq|inst_bne|inst_blt|inst_bge|inst_bltu|inst_bgeu|mem_we|inst_csrwr|inst_csrxchg) ? rd : rk;

    wire es_fwd_res_from_mem;
    wire es_fwd_csr, es_fwd_v; wire [4:0] es_fwd_d; wire [31:0] es_fwd_data;
    wire ms_fwd_csr, ms_fwd_v; wire [4:0] ms_fwd_d; wire [31:0] ms_fwd_data;

    assign {es_fwd_res_from_mem, es_fwd_csr, es_fwd_v, es_fwd_d, es_fwd_data} = es_forward_bus;
    // 兼容40位总线，防止高位溢出
    assign {ms_fwd_csr, ms_fwd_v, ms_fwd_d, ms_fwd_data} = ms_forward_bus[38:0];

    wire [31:0] rj_val = (raddr1_valid && es_fwd_v && es_fwd_d == rf_raddr1 && rf_raddr1 != 0) ? es_fwd_data :
                         (raddr1_valid && ms_fwd_v && ms_fwd_d == rf_raddr1 && rf_raddr1 != 0) ? ms_fwd_data :
                         (raddr1_valid && ws_to_rf_we && ws_to_rf_dest == rf_raddr1 && rf_raddr1 != 0) ? ws_to_rf_data : rf_rdata1;

    wire [31:0] rk_val = (raddr2_valid && es_fwd_v && es_fwd_d == rf_raddr2 && rf_raddr2 != 0) ? es_fwd_data :
                         (raddr2_valid && ms_fwd_v && ms_fwd_d == rf_raddr2 && rf_raddr2 != 0) ? ms_fwd_data :
                         (raddr2_valid && ws_to_rf_we && ws_to_rf_dest == rf_raddr2 && rf_raddr2 != 0) ? ws_to_rf_data : rf_rdata2;

    wire conflict_r1 = raddr1_valid && es_fwd_v && (es_fwd_d == rf_raddr1) && (rf_raddr1 != 0);
    wire conflict_r2 = raddr2_valid && es_fwd_v && (es_fwd_d == rf_raddr2) && (rf_raddr2 != 0);

    wire es_load_stall = es_fwd_res_from_mem && (conflict_r1 || conflict_r2);
    wire es_csr_stall  = es_fwd_csr && (conflict_r1 || conflict_r2);
    wire ms_csr_stall  = ms_fwd_csr && ms_fwd_v && ((raddr1_valid && ms_fwd_d == rf_raddr1 && rf_raddr1 != 0) || (raddr2_valid && ms_fwd_d == rf_raddr2 && rf_raddr2 != 0));

    assign ds_ready_go = !es_load_stall && !es_csr_stall && !ms_csr_stall;

    wire rj_lt_rk  = ($signed(rj_val) < $signed(rk_val));
    wire rj_ltu_rk = (rj_val < rk_val);

    // 验证分支预测是否成功
    wire actual_taken  = (inst_beq  && rj_val == rk_val) ||
                         (inst_bne  && rj_val != rk_val) ||
                         (inst_blt  && rj_lt_rk) ||
                         (inst_bge  && !rj_lt_rk) ||
                         (inst_bltu && rj_ltu_rk) ||
                         (inst_bgeu && !rj_ltu_rk) ||
                         inst_b || inst_bl || inst_jirl;

    wire [31:0] actual_target = (inst_b||inst_bl) ? (ds_pc + br_offs26) : (inst_jirl) ? (rj_val + br_offs16) : (ds_pc + br_offs16);

    wire mispredict = ds_valid && (
        (actual_taken != ds_pred_taken) ||
        (actual_taken && ds_pred_taken && (actual_target != ds_pred_target))
    );

    wire [31:0] correct_target = actual_taken ? actual_target : (ds_pc + 32'h4);

    assign br_taken = mispredict;
    assign br_bus = {mispredict && ds_valid, correct_target};

    wire src1_is_pc  = inst_b | inst_bl | inst_jirl | inst_pcaddu12i;
    wire src2_is_4   = inst_bl | inst_jirl;
    wire src2_is_imm = need_si12 | need_ui12 | need_si20 | need_ui5;

    wire [31:0] alu_src1 = src1_is_pc ? ds_pc : rj_val;
    wire [31:0] alu_src2 = src2_is_4 ? 32'd4 : src2_is_imm ? imm : rk_val;

    wire        ds_csr_re     = (inst_csrrd | inst_csrwr | inst_csrxchg) && ds_valid;
    wire        ds_ex         = inst_syscall | inst_break;
    wire [ 5:0] ds_ecode      = inst_syscall ? `ECODE_SYS : `ECODE_BRK;
    wire        ds_ertn       = inst_ertn;
    wire        ds_csr_we     = (inst_csrwr | inst_csrxchg) && ds_valid;
    wire [13:0] ds_csr_num    = ds_inst[23:10];
    wire [31:0] ds_csr_wmask  = inst_csrwr ? 32'hffffffff : inst_csrxchg ? rj_val : 32'b0;
    wire [31:0] ds_csr_wvalue = rk_val;

    assign ds_to_es_bus = {
        ds_csr_re, ds_ex, ds_ecode, ds_ertn, ds_csr_we, ds_csr_num, ds_csr_wmask, ds_csr_wvalue,
        alu_op, res_from_mem, grp_we, mem_we, dest, alu_src1, alu_src2, rk_val, ds_pc,
        ls_op
    };
endmodule
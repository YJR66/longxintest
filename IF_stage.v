`include "mycpu.h"

module IF_stage(
    input  wire        clk,
    input  wire        resetn,

    input  wire        ds_allowin,
    output wire        fs_to_ds_valid,
    output wire [`IF_TO_ID_WD-1:0] fs_to_ds_bus,

    input  wire [33:0] br_bus,

    input  wire        wb_ex,
    input  wire [31:0] wb_ex_entry,
    input  wire        wb_ertn,
    input  wire [31:0] wb_era,

    output wire        inst_sram_en,
    output wire [ 3:0] inst_sram_we,
    output wire [31:0] inst_sram_addr,
    output wire [31:0] inst_sram_wdata,
    input  wire [31:0] inst_sram_rdata
);

    reg         fs_valid;
    wire        fs_ready_go;
    wire        fs_allowin;
    wire        to_fs_valid;

    wire [31:0] seq_pc;
    wire [31:0] nextpc;

    wire        br_taken;
    wire [31:0] br_target;
    assign {br_taken, br_target} = br_bus;

    reg  [31:0] fs_pc;

    wire pipeline_flush = wb_ex | wb_ertn;

    assign fs_ready_go    = 1'b1;
    assign fs_allowin     = !fs_valid || fs_ready_go && ds_allowin || pipeline_flush;
    assign fs_to_ds_valid = fs_valid && fs_ready_go && !pipeline_flush;

    assign to_fs_valid  = ~resetn ? 1'b0 : 1'b1;
    assign seq_pc       = fs_pc + 3'h4;


    wire [31:0] fs_inst = inst_sram_rdata;
    wire [ 5:0] fs_op_31_26 = fs_inst[31:26];
    
    wire fs_is_b  = (fs_op_31_26 == 6'h14);
    wire fs_is_bl = (fs_op_31_26 == 6'h15);
    wire fs_is_cond_br = (fs_op_31_26 == 6'h16) || (fs_op_31_26 == 6'h17) || 
                         (fs_op_31_26 == 6'h18) || (fs_op_31_26 == 6'h19) || 
                         (fs_op_31_26 == 6'h1a) || (fs_op_31_26 == 6'h1b);

    wire [31:0] fs_br_offs26 = {{4{fs_inst[9]}}, fs_inst[9:0], fs_inst[25:10], 2'b0};
    wire [31:0] fs_br_offs16 = {{14{fs_inst[25]}}, fs_inst[25:10], 2'b0};

    
    wire fs_pred_taken = (fs_is_b | fs_is_bl) | (fs_is_cond_br & fs_inst[25]);
    wire [31:0] fs_pred_target = (fs_is_b | fs_is_bl) ? (fs_pc + fs_br_offs26) : (fs_pc + fs_br_offs16);

    
    assign nextpc       = wb_ex    ? wb_ex_entry :
                          wb_ertn  ? wb_era      :
                          br_taken ? br_target   : // 此时 br_taken 意味着预测失败
                          fs_pred_taken ? fs_pred_target : 
                                     seq_pc;

    always @(posedge clk) begin
        if (~resetn) begin
            fs_valid <= 1'b0;
        end else if (fs_allowin) begin
            fs_valid <= to_fs_valid;
        end

        if (~resetn) begin
            fs_pc <= 32'h1c000000 - 32'h4; 
        end else if (to_fs_valid && fs_allowin) begin
            fs_pc <= nextpc;
        end
    end

    assign inst_sram_en    = to_fs_valid && fs_allowin;
    assign inst_sram_we    = 4'h0;
    assign inst_sram_addr  = nextpc; 
    assign inst_sram_wdata = 32'b0;

    // 将预测结果随指令一起发送给 ID 级
    assign fs_to_ds_bus = {fs_pred_taken, fs_pred_target, fs_pc, fs_inst};

endmodule
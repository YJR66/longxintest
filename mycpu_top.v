`include "mycpu.h"

module mycpu_top(
    input  wire        clk,
    input  wire        resetn,
    output wire        inst_sram_en,
    output wire [ 3:0] inst_sram_we,
    output wire [31:0] inst_sram_addr,
    output wire [31:0] inst_sram_wdata,
    input  wire [31:0] inst_sram_rdata,
    
    output wire        data_sram_en,
    output wire [ 3:0] data_sram_we,
    output wire [31:0] data_sram_addr,
    output wire [31:0] data_sram_wdata,
    input  wire [31:0] data_sram_rdata,
    
    output wire [31:0] debug_wb_pc,
    output wire [ 3:0] debug_wb_rf_we,
    output wire [ 4:0] debug_wb_rf_wnum,
    output wire [31:0] debug_wb_rf_wdata
);

    wire ds_allowin, es_allowin, ms_allowin, ws_allowin;
    wire fs_to_ds_valid, ds_to_es_valid, es_to_ms_valid, ms_to_ws_valid;
    wire [`IF_TO_ID_WD-1:0]   fs_to_ds_bus;
    wire [`ID_TO_EXE_WD-1:0]  ds_to_es_bus;
    wire [`EXE_TO_MEM_WD-1:0] es_to_ms_bus;
    wire [`MEM_TO_WB_WD-1:0]  ms_to_ws_bus;

    wire [`FORWARD_WD-1:0] es_forward_bus;
    wire [`FORWARD_WD-1:0] ms_forward_bus;
    wire [33:0]            br_bus;

    wire [ 4:0] rf_raddr1, rf_raddr2;
    wire [31:0] rf_rdata1, rf_rdata2;
    wire        ws_to_rf_we;
    wire [ 4:0] ws_to_rf_dest;
    wire [31:0] ws_to_rf_data;

    wire        wb_ex;
    wire        wb_ertn;
    wire [31:0] wb_ex_entry;
    wire [31:0] wb_era;
    
    wire pipeline_flush = wb_ex | wb_ertn;
    wire ms_ex_to_es; //新增连线

    IF_stage u_IF_stage(
        .clk            (clk            ),
        .resetn         (resetn         ),
        .ds_allowin     (ds_allowin     ),
        .fs_to_ds_valid (fs_to_ds_valid ),
        .fs_to_ds_bus   (fs_to_ds_bus   ),
        .br_bus         (br_bus         ),
        .wb_ex          (wb_ex          ),
        .wb_ex_entry    (wb_ex_entry    ), 
        .wb_ertn        (wb_ertn        ),
        .wb_era         (wb_era         ), 
        .inst_sram_en   (inst_sram_en   ),
        .inst_sram_we   (inst_sram_we   ),
        .inst_sram_addr (inst_sram_addr ),
        .inst_sram_wdata(inst_sram_wdata),
        .inst_sram_rdata(inst_sram_rdata)
    );

    ID_stage u_ID_stage(
        .clk            (clk            ),
        .resetn         (resetn         ),
        .es_allowin     (es_allowin     ),
        .ds_allowin     (ds_allowin     ),
        .fs_to_ds_valid (fs_to_ds_valid ),
        .fs_to_ds_bus   (fs_to_ds_bus   ),
        .ds_to_es_valid (ds_to_es_valid ),
        .ds_to_es_bus   (ds_to_es_bus   ),
        .br_bus         (br_bus         ),
        .rf_raddr1      (rf_raddr1      ),
        .rf_rdata1      (rf_rdata1      ),
        .rf_raddr2      (rf_raddr2      ),
        .rf_rdata2      (rf_rdata2      ),
        .ws_to_rf_we    (ws_to_rf_we    ),
        .ws_to_rf_dest  (ws_to_rf_dest  ),
        .ws_to_rf_data  (ws_to_rf_data  ),
        .es_forward_bus (es_forward_bus ),
        .ms_forward_bus (ms_forward_bus ),
        .wb_ex          (pipeline_flush )
    );

    EXE_stage u_EXE_stage(
        .clk            (clk            ),
        .resetn         (resetn         ),
        .ms_allowin     (ms_allowin     ),
        .es_allowin     (es_allowin     ),
        .ds_to_es_valid (ds_to_es_valid ),
        .ds_to_es_bus   (ds_to_es_bus   ),
        .es_to_ms_valid (es_to_ms_valid ),
        .es_to_ms_bus   (es_to_ms_bus   ),
        .es_forward_bus (es_forward_bus ),
        .data_sram_en   (data_sram_en   ),
        .data_sram_we   (data_sram_we   ),
        .data_sram_addr (data_sram_addr ),
        .data_sram_wdata(data_sram_wdata),
        .wb_ex          (pipeline_flush ),
        .ms_ex_to_es    (ms_ex_to_es    ) // 接入警报
    );

    MEM_stage u_MEM_stage(
        .clk            (clk            ),
        .resetn         (resetn         ),
        .ws_allowin     (ws_allowin     ),
        .ms_allowin     (ms_allowin     ),
        .es_to_ms_valid (es_to_ms_valid ),
        .es_to_ms_bus   (es_to_ms_bus   ),
        .ms_to_ws_valid (ms_to_ws_valid ),
        .ms_to_ws_bus   (ms_to_ws_bus   ),
        .ms_forward_bus (ms_forward_bus ),
        .data_sram_rdata(data_sram_rdata),
        .wb_ex          (pipeline_flush ),
        .ms_ex_to_es    (ms_ex_to_es    ) //发出警报
    );

    WB_stage u_WB_stage(
        .clk              (clk            ),
        .resetn           (resetn         ),
        .ws_allowin       (ws_allowin     ),
        .ms_to_ws_valid   (ms_to_ws_valid ),
        .ms_to_ws_bus     (ms_to_ws_bus   ),
        .ws_to_rf_we      (ws_to_rf_we    ),
        .ws_to_rf_dest    (ws_to_rf_dest  ),
        .ws_to_rf_data    (ws_to_rf_data  ),
        .wb_ex            (wb_ex          ),
        .wb_ex_entry      (wb_ex_entry    ),
        .wb_ertn          (wb_ertn        ),
        .wb_era           (wb_era         ),
        .debug_wb_pc      (debug_wb_pc      ),
        .debug_wb_rf_we   (debug_wb_rf_we   ),
        .debug_wb_rf_wnum (debug_wb_rf_wnum ),
        .debug_wb_rf_wdata(debug_wb_rf_wdata)
    );

    regfile u_regfile(
        .clk    (clk            ),
        .raddr1 (rf_raddr1      ),
        .rdata1 (rf_rdata1      ),
        .raddr2 (rf_raddr2      ),
        .rdata2 (rf_rdata2      ),
        .we     (ws_to_rf_we    ),
        .waddr  (ws_to_rf_dest  ),
        .wdata  (ws_to_rf_data  )
    );

endmodule
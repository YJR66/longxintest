`include "mycpu.h"

module csr(
    input  wire        clk,
    input  wire        resetn,
    input  wire [13:0] csr_raddr,
    output wire [31:0] csr_rdata,
    input  wire        csr_we,
    input  wire [13:0] csr_waddr,
    input  wire [31:0] csr_wmask,
    input  wire [31:0] csr_wdata,
    input  wire        wb_ex,
    input  wire [ 5:0] wb_ecode,
    input  wire [ 8:0] wb_esubcode,
    input  wire [31:0] wb_pc,
    input  wire        wb_ertn,
    output wire        has_int,
    output wire [31:0] ex_entry,
    output wire [31:0] era_data
);

    reg [31:0] csr_crmd, csr_prmd, csr_estat, csr_era, csr_eentry;
    reg [31:0] csr_save0, csr_save1, csr_save2, csr_save3, csr_tid;
    reg [12:0] csr_ecfg_lie;
    
    // 定时器核心
    reg        csr_tcfg_en, csr_tcfg_periodic;
    reg [29:0] csr_tcfg_initval;
    reg [31:0] timer_cnt;
    reg        timer_int;

    always @(posedge clk) begin
        if (~resetn) csr_crmd <= 32'h00000008; // 默认态
        else if (wb_ex) csr_crmd <= {csr_crmd[31:3], 3'b000};
        else if (wb_ertn) csr_crmd <= {csr_crmd[31:3], csr_prmd[2:0]};
        else if (csr_we && csr_waddr == `CSR_CRMD) csr_crmd <= (csr_crmd & ~csr_wmask) | (csr_wdata & csr_wmask);
    end

    always @(posedge clk) begin
        if (~resetn) csr_prmd <= 32'b0;
        else if (wb_ex) csr_prmd <= {csr_prmd[31:3], csr_crmd[2:0]};
        else if (csr_we && csr_waddr == `CSR_PRMD) csr_prmd <= (csr_prmd & ~csr_wmask) | (csr_wdata & csr_wmask);
    end

    always @(posedge clk) begin
        if (~resetn) csr_ecfg_lie <= 13'b0;
        else if (csr_we && csr_waddr == `CSR_ECFG) csr_ecfg_lie <= (csr_ecfg_lie & ~csr_wmask[12:0]) | (csr_wdata[12:0] & csr_wmask[12:0]);
    end

    always @(posedge clk) begin
        if (~resetn) csr_estat <= 32'b0;
        else begin
            if (wb_ex) begin
                csr_estat[21:16] <= wb_ecode;
                csr_estat[30:22] <= wb_esubcode;
            end
            if (csr_we && csr_waddr == `CSR_ESTAT) 
                csr_estat[1:0] <= (csr_estat[1:0] & ~csr_wmask[1:0]) | (csr_wdata[1:0] & csr_wmask[1:0]);
            csr_estat[11] <= timer_int; // 硬件实时更新定时器中断位
        end
    end

    always @(posedge clk) begin
        if (~resetn) csr_era <= 32'b0;
        else if (wb_ex) csr_era <= wb_pc;
        else if (csr_we && csr_waddr == `CSR_ERA) csr_era <= (csr_era & ~csr_wmask) | (csr_wdata & csr_wmask);
    end

    always @(posedge clk) begin
        if (~resetn) csr_eentry <= 32'b0;
        else if (csr_we && csr_waddr == `CSR_EENTRY) csr_eentry <= (csr_eentry & ~csr_wmask) | (csr_wdata & csr_wmask);
    end

    always @(posedge clk) begin if (~resetn) csr_save0 <= 0; else if (csr_we && csr_waddr == `CSR_SAVE0) csr_save0 <= (csr_save0 & ~csr_wmask) | (csr_wdata & csr_wmask); end
    always @(posedge clk) begin if (~resetn) csr_save1 <= 0; else if (csr_we && csr_waddr == `CSR_SAVE1) csr_save1 <= (csr_save1 & ~csr_wmask) | (csr_wdata & csr_wmask); end
    always @(posedge clk) begin if (~resetn) csr_save2 <= 0; else if (csr_we && csr_waddr == `CSR_SAVE2) csr_save2 <= (csr_save2 & ~csr_wmask) | (csr_wdata & csr_wmask); end
    always @(posedge clk) begin if (~resetn) csr_save3 <= 0; else if (csr_we && csr_waddr == `CSR_SAVE3) csr_save3 <= (csr_save3 & ~csr_wmask) | (csr_wdata & csr_wmask); end
    always @(posedge clk) begin if (~resetn) csr_tid   <= 0; else if (csr_we && csr_waddr == `CSR_TID)   csr_tid   <= (csr_tid & ~csr_wmask) | (csr_wdata & csr_wmask); end

    // 定时器倒计时运转逻辑
    always @(posedge clk) begin
        if (~resetn) begin
            csr_tcfg_en <= 0; csr_tcfg_periodic <= 0; csr_tcfg_initval <= 0;
        end else if (csr_we && csr_waddr == `CSR_TCFG) begin
            csr_tcfg_en <= csr_wdata[0]; csr_tcfg_periodic <= csr_wdata[1]; csr_tcfg_initval <= csr_wdata[31:2];
        end
    end

    always @(posedge clk) begin
        if (~resetn) timer_cnt <= 32'hffffffff;
        else if (csr_we && csr_waddr == `CSR_TCFG) timer_cnt <= {csr_wdata[31:2], 2'b0};
        else if (csr_tcfg_en) begin
            if (timer_cnt != 0) timer_cnt <= timer_cnt - 1'b1;
            else if (csr_tcfg_periodic) timer_cnt <= {csr_tcfg_initval, 2'b0};
            else timer_cnt <= 32'hffffffff;
        end
    end

    always @(posedge clk) begin
        if (~resetn) timer_int <= 1'b0;
        else if (csr_we && csr_waddr == `CSR_TICLR && csr_wdata[0]) timer_int <= 1'b0;
        else if (csr_tcfg_en && timer_cnt == 0) timer_int <= 1'b1;
    end

    wire [31:0] csr_tcfg = {csr_tcfg_initval, csr_tcfg_periodic, csr_tcfg_en};
    wire [31:0] csr_ecfg = {19'b0, csr_ecfg_lie};

    assign csr_rdata = 
        {32{csr_raddr == `CSR_CRMD  }} & csr_crmd   |
        {32{csr_raddr == `CSR_PRMD  }} & csr_prmd   |
        {32{csr_raddr == `CSR_ECFG  }} & csr_ecfg   |
        {32{csr_raddr == `CSR_ESTAT }} & csr_estat  |
        {32{csr_raddr == `CSR_ERA   }} & csr_era    |
        {32{csr_raddr == `CSR_EENTRY}} & csr_eentry |
        {32{csr_raddr == `CSR_SAVE0 }} & csr_save0  |
        {32{csr_raddr == `CSR_SAVE1 }} & csr_save1  |
        {32{csr_raddr == `CSR_SAVE2 }} & csr_save2  |
        {32{csr_raddr == `CSR_SAVE3 }} & csr_save3  |
        {32{csr_raddr == `CSR_TID   }} & csr_tid    |
        {32{csr_raddr == `CSR_TCFG  }} & csr_tcfg   |
        {32{csr_raddr == `CSR_TVAL  }} & timer_cnt  ;

    // 当 IE打开，且存在匹配的中断请求时，产生中断
    assign has_int = csr_crmd[2] && ((csr_estat[12:0] & csr_ecfg_lie) != 13'b0);
    assign ex_entry = csr_eentry;
    assign era_data = csr_era;

endmodule
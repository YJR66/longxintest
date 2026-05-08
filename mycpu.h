`ifndef MYCPU_H
`define MYCPU_H

`define ALU_ADD   19'h00001
`define ALU_SUB   19'h00002
`define ALU_SLT   19'h00004
`define ALU_SLTU  19'h00008
`define ALU_AND   19'h00010
`define ALU_NOR   19'h00020
`define ALU_OR    19'h00040
`define ALU_XOR   19'h00080
`define ALU_SLL   19'h00100
`define ALU_SRL   19'h00200
`define ALU_SRA   19'h00400
`define ALU_LUI   19'h00800
// 新增：乘除法操作码
`define ALU_MUL   19'h01000
`define ALU_MULH  19'h02000
`define ALU_MULHU 19'h04000
`define ALU_DIV   19'h08000
`define ALU_MOD   19'h10000
`define ALU_DIVU  19'h20000
`define ALU_MODU  19'h40000

`define CSR_CRMD   14'h0000 
`define CSR_PRMD   14'h0001 
`define CSR_ECFG   14'h0004
`define CSR_ESTAT  14'h0005 
`define CSR_ERA    14'h0006 
`define CSR_EENTRY 14'h000c 
`define CSR_SAVE0  14'h0030 
`define CSR_SAVE1  14'h0031 
`define CSR_SAVE2  14'h0032 
`define CSR_SAVE3  14'h0033 
`define CSR_TID    14'h0040
`define CSR_TCFG   14'h0041
`define CSR_TVAL   14'h0042
`define CSR_TICLR  14'h0044

`define ECODE_INT  6'h00  
`define ECODE_SYS  6'h0b  
`define ECODE_BRK  6'h0c  

`define IF_TO_ID_WD    97
`define ID_TO_EXE_WD   250  // 拓宽
`define EXE_TO_MEM_WD  199  // 拓宽
`define MEM_TO_WB_WD   159  
`define FORWARD_WD     40 

`endif
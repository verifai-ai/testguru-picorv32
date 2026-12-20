// Formal wrapper for reachability (cover) checks of picorv32.
// All environment inputs are free, so the solver may choose any instruction stream,
// memory timing, IRQ pattern and PCPI response.
module cov_top #(
	parameter RVC = 1, IRQ = 1, QREGS = 1, DUAL = 1, PCPI = 1, MUL = 1, DIV = 1,
	parameter ILL = 1, MIS = 1, CNT = 1, CNT64 = 1, TWOCMP = 0, TWOALU = 0
) (
	input clk,
	input mem_ready,
	input [31:0] mem_rdata,
	input [31:0] irq,
	input pcpi_wr, pcpi_wait, pcpi_ready,
	input [31:0] pcpi_rd
);
	reg resetn = 0;
	always @(posedge clk) resetn <= 1;

	wire trap, mem_valid, mem_instr;
	wire [31:0] mem_addr, mem_wdata, eoi;
	wire [3:0] mem_wstrb;
	wire pcpi_valid;
	wire [31:0] pcpi_insn, pcpi_rs1, pcpi_rs2;

	picorv32 #(
		.COMPRESSED_ISA(RVC), .ENABLE_IRQ(IRQ), .ENABLE_IRQ_QREGS(QREGS),
		.ENABLE_REGS_DUALPORT(DUAL), .ENABLE_PCPI(PCPI), .ENABLE_MUL(MUL), .ENABLE_DIV(DIV),
		.CATCH_ILLINSN(ILL), .CATCH_MISALIGN(MIS), .ENABLE_COUNTERS(CNT), .ENABLE_COUNTERS64(CNT64),
		.TWO_CYCLE_COMPARE(TWOCMP), .TWO_CYCLE_ALU(TWOALU),
		.STACKADDR(32'h0000_f000)
	) cpu (
		.clk(clk), .resetn(resetn), .trap(trap),
		.mem_valid(mem_valid), .mem_instr(mem_instr), .mem_ready(mem_ready),
		.mem_addr(mem_addr), .mem_wdata(mem_wdata), .mem_wstrb(mem_wstrb), .mem_rdata(mem_rdata),
		.pcpi_valid(pcpi_valid), .pcpi_insn(pcpi_insn), .pcpi_rs1(pcpi_rs1), .pcpi_rs2(pcpi_rs2),
		.pcpi_wr(pcpi_wr), .pcpi_rd(pcpi_rd), .pcpi_wait(pcpi_wait), .pcpi_ready(pcpi_ready),
		.irq(irq), .eoi(eoi)
	);
endmodule

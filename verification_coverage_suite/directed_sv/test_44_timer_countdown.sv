// Test 44: Timer countdown to zero and timer interrupt
`timescale 1 ns / 1 ps

module testbench;
    reg clk = 1;
    reg resetn = 0;
    wire trap;
    
    wire mem_valid;
    wire mem_instr;
    reg mem_ready;
    wire [31:0] mem_addr;
    wire [31:0] mem_wdata;
    wire [3:0] mem_wstrb;
    reg [31:0] mem_rdata;
    
    reg [31:0] irq;
    wire [31:0] eoi;
    
    picorv32 #(
        .ENABLE_IRQ(1),
        .ENABLE_IRQ_TIMER(1),
        .ENABLE_IRQ_QREGS(1),
        .PROGADDR_RESET(32'h0000_0000),
        .PROGADDR_IRQ(32'h0000_0010)
    ) uut (
        .clk(clk),
        .resetn(resetn),
        .trap(trap),
        .mem_valid(mem_valid),
        .mem_instr(mem_instr),
        .mem_ready(mem_ready),
        .mem_addr(mem_addr),
        .mem_wdata(mem_wdata),
        .mem_wstrb(mem_wstrb),
        .mem_rdata(mem_rdata),
        .irq(irq),
        .eoi(eoi)
    );
    
    always #5 clk = ~clk;
    
    reg [31:0] memory [0:255];
    
    initial begin
        irq = 0;
        mem_ready = 0;
        
        // Program: Set timer to small value, wait for it to expire
        memory[0] = 32'h00000093;  // addi x1, x0, 0 (clear x1)
        memory[1] = 32'h00500113;  // addi x2, x0, 5 (timer value = 5 cycles)

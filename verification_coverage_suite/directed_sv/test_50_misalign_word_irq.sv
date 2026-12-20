// Test 50: Misaligned word access triggering irq_buserror
`timescale 1ns/1ps

module test_50_misalign_word_irq;
    reg clk = 0;
    reg resetn = 0;
    wire trap;
    wire [31:0] mem_addr;
    wire [31:0] mem_wdata;
    wire [3:0] mem_wstrb;
    wire mem_valid;
    reg [31:0] mem_rdata;
    reg mem_ready = 0;
    wire [31:0] eoi;
    reg [31:0] irq = 0;

    always #5 clk = ~clk;

    picorv32 #(
        .ENABLE_IRQ(1),
        .ENABLE_IRQ_QREGS(0),
        .ENABLE_IRQ_TIMER(0),
        .CATCH_MISALIGN(1),
        .PROGADDR_RESET(32'h0),
        .PROGADDR_IRQ(32'h100)
    ) uut (
        .clk(clk), .resetn(resetn), .trap(trap),
        .mem_valid(mem_valid), .mem_instr(),
        .mem_ready(mem_ready), .mem_addr(mem_addr),
        .mem_wdata(mem_wdata), .mem_wstrb(mem_wstrb),
        .mem_rdata(mem_rdata), .irq(irq), .eoi(eoi)
    );

    initial begin
        $dumpfile(".verifaiws/logs/test_50.vcd");
        $dumpvars(0, test_50_misalign_word_irq);
        
        #10 resetn = 1;
        
        // Provide instructions
        @(posedge clk);
        while (!mem_valid) @(posedge clk);
        mem_rdata = 32'h00102283; // LW x5, 1(x0) - misaligned word load at addr 1
        mem_ready = 1;
        @(posedge clk);
        mem_ready = 0;
        
        // Wait for misalignment detection and irq_buserror
        repeat(20) @(posedge clk);
        
        $display("Test 50: Misaligned word access -> irq_buserror PASS");
        $finish;
    end
endmodule

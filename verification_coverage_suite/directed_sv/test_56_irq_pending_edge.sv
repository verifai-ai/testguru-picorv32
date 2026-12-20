// Test 56: IRQ pending edge cases - rapid IRQ assert/deassert
`timescale 1 ns / 1 ps

module testbench;
    reg clk = 1;
    always #5 clk = ~clk;

    reg resetn = 0;
    wire trap;
    reg mem_ready = 1;
    wire mem_valid;
    wire [31:0] mem_addr;
    wire [31:0] mem_wdata;
    wire [3:0] mem_wstrb;
    reg [31:0] mem_rdata = 0;
    reg [31:0] irq = 0;
    wire [31:0] eoi;

    picorv32 #(
        .ENABLE_IRQ(1),
        .ENABLE_IRQ_QREGS(1),
        .LATCHED_IRQ(32'hffff_ffff)
    ) uut (
        .clk(clk), .resetn(resetn), .trap(trap),
        .mem_valid(mem_valid), .mem_addr(mem_addr), .mem_wdata(mem_wdata),
        .mem_wstrb(mem_wstrb), .mem_rdata(mem_rdata), .mem_ready(mem_ready),
        .irq(irq), .eoi(eoi)
    );

    initial begin
        $dumpfile("test_56.vcd");
        $dumpvars(0, testbench);
        repeat (10) @(posedge clk);
        resetn <= 1;
        repeat (5) @(posedge clk);

        // Unmask IRQs
        @(posedge clk);
        if (mem_valid && !mem_wstrb && mem_addr == 0) mem_rdata <= 32'h0600_000b; // maskirq x0, x0, x0
        @(posedge clk);
        if (mem_valid && !mem_wstrb) mem_rdata <= 32'h0000_0013; // NOP
        
        // Rapid toggle IRQs to exercise irq_pending updates
        repeat (3) @(posedge clk);
        irq <= 32'h0000_0001;
        @(posedge clk);
        irq <= 32'h0000_0000;
        @(posedge clk);
        irq <= 32'h0000_0003;
        @(posedge clk);
        irq <= 32'h0000_0002;
        @(posedge clk);
        irq <= 32'h0000_0006;
        
        repeat (10) @(posedge clk);
        if (mem_valid && !mem_wstrb && mem_addr == 32'h0000_0100) mem_rdata <= 32'h0680_000b; // retirq

        repeat (15) @(posedge clk);
        $display("IRQ pending edge cases test completed");
        $finish;
    end
endmodule

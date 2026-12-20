// Test 58: Dynamic IRQ mask updates (maskirq changing mask)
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
        .PROGADDR_IRQ(32'h0000_0100)
    ) uut (
        .clk(clk), .resetn(resetn), .trap(trap),
        .mem_valid(mem_valid), .mem_addr(mem_addr), .mem_wdata(mem_wdata),
        .mem_wstrb(mem_wstrb), .mem_rdata(mem_rdata), .mem_ready(mem_ready),
        .irq(irq), .eoi(eoi)
    );

    initial begin
        $dumpfile("test_58.vcd");
        $dumpvars(0, testbench);
        repeat (10) @(posedge clk);
        resetn <= 1;
        repeat (5) @(posedge clk);

        // Load x1 with mask value 0xFFFF_FFF0 (mask out lower 4 IRQs)
        @(posedge clk);
        if (mem_valid && !mem_wstrb && mem_addr == 0) mem_rdata <= 32'h000f_f0b7; // lui x1, 0xff
        @(posedge clk);
        if (mem_valid && !mem_wstrb && mem_addr == 4) mem_rdata <= 32'hff008093; // addi x1, x1, -16
        @(posedge clk);
        if (mem_valid && !mem_wstrb && mem_addr == 8) mem_rdata <= 32'h0600_808b; // maskirq x1, x0, x1
        @(posedge clk);
        if (mem_valid && !mem_wstrb) mem_rdata <= 32'h0000_0013; // NOP

        // Assert IRQ 2 (should be masked)
        repeat (3) @(posedge clk);
        irq <= 32'h0000_0004;
        repeat (10) @(posedge clk);

        // Now unmask all
        if (mem_valid && !mem_wstrb) mem_rdata <= 32'h0600_000b; // maskirq x0, x0, x0
        repeat (3) @(posedge clk);
        
        // IRQ should now trigger
        repeat (10) @(posedge clk);
        if (mem_valid && !mem_wstrb && mem_addr == 32'h0000_0100) mem_rdata <= 32'h0680_000b; // retirq

        repeat (10) @(posedge clk);
        $display("IRQ mask update test completed");
        $finish;
    end
endmodule

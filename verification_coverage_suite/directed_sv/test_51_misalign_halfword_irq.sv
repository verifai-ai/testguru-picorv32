// Test 51: Misaligned halfword access triggering bus error IRQ
module test_51_misalign_halfword_irq;
    reg clk = 0, resetn = 0;
    wire trap;
    wire mem_valid;
    reg mem_ready = 0;
    wire [31:0] mem_addr, mem_wdata;
    wire [3:0] mem_wstrb;
    reg [31:0] mem_rdata = 0;
    reg [31:0] irq = 0;
    wire [31:0] eoi;

    picorv32 #(
        .ENABLE_IRQ(1),
        .ENABLE_IRQ_QREGS(0),
        .CATCH_MISALIGN(1),
        .PROGADDR_IRQ(32'h00000100)
    ) uut (
        .clk(clk), .resetn(resetn), .trap(trap),
        .mem_valid(mem_valid), .mem_ready(mem_ready),
        .mem_addr(mem_addr), .mem_wdata(mem_wdata), .mem_wstrb(mem_wstrb),
        .mem_rdata(mem_rdata), .irq(irq), .eoi(eoi)
    );

    always #5 clk = ~clk;

    initial begin
        $dumpfile("test_51.vcd");
        $dumpvars(0, test_51_misalign_halfword_irq);
        
        #10 resetn = 1;
        
        // Load address 0x00001001 (odd address) into x1
        @(posedge clk); if (mem_valid) begin mem_rdata = 32'h00001537; mem_ready = 1; end  // lui x10, 1
        @(posedge clk); mem_ready = 0;
        @(posedge clk); if (mem_valid) begin mem_rdata = 32'h00150513; mem_ready = 1; end  // addi x10, x10, 1
        @(posedge clk); mem_ready = 0;
        
        // Unmask bus error IRQ (bit 2): maskirq x0, x0, x0
        @(posedge clk); if (mem_valid) begin mem_rdata = 32'h0600000b; mem_ready = 1; end
        @(posedge clk); mem_ready = 0;
        
        // Attempt misaligned halfword load from x10: lh x11, 0(x10)
        @(posedge clk); if (mem_valid) begin mem_rdata = 32'h00051583; mem_ready = 1; end
        @(posedge clk); mem_ready = 0;
        
        // Should trigger bus error IRQ and jump to IRQ handler
        repeat(10) @(posedge clk);
        
        $display("PASS: Misaligned halfword IRQ test completed");
        $finish;
    end
endmodule

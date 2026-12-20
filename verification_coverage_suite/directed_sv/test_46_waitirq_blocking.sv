// Test: WAITIRQ instruction blocking when no IRQ pending
module test_46_waitirq_blocking;
    reg clk = 0, resetn = 0;
    reg [31:0] irq = 0;
    wire [31:0] eoi;
    wire trap, mem_valid, mem_instr;
    wire [31:0] mem_addr, mem_wdata;
    wire [3:0] mem_wstrb;
    reg [31:0] mem_rdata;
    reg mem_ready = 0;

    picorv32 #(.ENABLE_IRQ(1), .ENABLE_IRQ_TIMER(1)) uut (
        .clk(clk), .resetn(resetn), .trap(trap),
        .mem_valid(mem_valid), .mem_instr(mem_instr), .mem_ready(mem_ready),
        .mem_addr(mem_addr), .mem_wdata(mem_wdata), .mem_wstrb(mem_wstrb),
        .mem_rdata(mem_rdata), .irq(irq), .eoi(eoi)
    );

    always #5 clk = ~clk;

    initial begin
        $dumpfile(".verifaiws/test_46_waitirq_blocking.vcd");
        $dumpvars(0, test_46_waitirq_blocking);
        
        #20 resetn = 1;
        
        // Unmask all IRQs
        repeat(2) @(posedge clk);
        if (mem_valid && mem_instr) begin
            mem_rdata = 32'h0600000b; // maskirq x0,x0,x0
            mem_ready = 1;
            @(posedge clk);
            mem_ready = 0;
        end
        
        // Execute WAITIRQ with no pending IRQ (should block)
        repeat(2) @(posedge clk);
        if (mem_valid && mem_instr) begin
            mem_rdata = 32'h0400000b; // waitirq
            mem_ready = 1;
            @(posedge clk);
            mem_ready = 0;
        end
        
        // Let it wait for 10 cycles, then assert IRQ
        repeat(10) @(posedge clk);
        irq[4] = 1; // Assert external IRQ
        
        repeat(20) @(posedge clk);
        $finish;
    end
endmodule

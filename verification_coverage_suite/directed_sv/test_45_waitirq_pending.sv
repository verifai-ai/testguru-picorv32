// Test 45: WAITIRQ with pending IRQ - returns immediately with irq_pending value
module test_45_waitirq_pending;
    reg clk = 0;
    reg resetn = 0;
    wire trap;
    wire [31:0] mem_addr;
    wire mem_valid, mem_instr;
    reg mem_ready = 0;
    wire [31:0] mem_wdata;
    wire [3:0] mem_wstrb;
    reg [31:0] mem_rdata;
    reg [31:0] irq = 0;
    wire [31:0] eoi;

    picorv32 #(.ENABLE_IRQ(1), .ENABLE_IRQ_QREGS(1), .ENABLE_IRQ_TIMER(0)) uut (
        .clk(clk), .resetn(resetn), .trap(trap),
        .mem_valid(mem_valid), .mem_instr(mem_instr), .mem_ready(mem_ready),
        .mem_addr(mem_addr), .mem_wdata(mem_wdata), .mem_wstrb(mem_wstrb),
        .mem_rdata(mem_rdata), .irq(irq), .eoi(eoi)
    );

    always #5 clk = ~clk;

    initial begin
        $dumpfile("test_45_waitirq_pending.vcd");
        $dumpvars(0, test_45_waitirq_pending);
        
        #10 resetn = 1;
        irq[5] = 1;  // Set IRQ bit 5
        
        repeat(5) @(posedge clk);
        
        // Unmask all IRQs
        if (mem_valid && mem_instr) begin
            mem_rdata = 32'h0600000b;  // maskirq x0, x0, x0
            mem_ready = 1;
        end
        @(posedge clk) mem_ready = 0;
        
        repeat(5) @(posedge clk);
        
        // Execute WAITIRQ - should return immediately with irq_pending
        if (mem_valid && mem_instr) begin
            mem_rdata = 32'h0400000b;  // waitirq
            mem_ready = 1;
        end
        @(posedge clk) mem_ready = 0;
        
        repeat(10) @(posedge clk);
        
        $display("WAITIRQ with pending IRQ test completed");
        $finish;
    end
endmodule

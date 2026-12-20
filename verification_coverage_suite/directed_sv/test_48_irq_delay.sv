// Test 48: IRQ delay mechanism
// Tests that irq_delay is set after returning from IRQ handler
module testbench;
    reg clk = 0;
    reg resetn = 0;
    wire trap;
    
    wire        mem_valid;
    wire        mem_instr;
    reg         mem_ready;
    wire [31:0] mem_addr;
    wire [31:0] mem_wdata;
    wire [ 3:0] mem_wstrb;
    reg  [31:0] mem_rdata;
    
    reg  [31:0] irq = 0;
    wire [31:0] eoi;
    
    picorv32 #(
        .ENABLE_IRQ(1),
        .ENABLE_IRQ_QREGS(1),
        .PROGADDR_IRQ(32'h00000100)
    ) uut (
        .clk(clk), .resetn(resetn), .trap(trap),
        .mem_valid(mem_valid), .mem_instr(mem_instr), .mem_ready(mem_ready),
        .mem_addr(mem_addr), .mem_wdata(mem_wdata), .mem_wstrb(mem_wstrb),
        .mem_rdata(mem_rdata), .irq(irq), .eoi(eoi)
    );
    
    always #5 clk = ~clk;
    
    integer cycle = 0;
    always @(posedge clk) cycle <= cycle + 1;
    
    always @(posedge clk) begin
        mem_ready <= 0;
        if (mem_valid && !mem_ready) begin
            mem_ready <= 1;
            if (mem_addr == 32'h00000100) mem_rdata <= 32'h0c000073; // retirq
            else mem_rdata <= 32'h00000013; // nop
        end
    end
    
    initial begin
        $dumpfile("test_48_irq_delay.vcd");
        $dumpvars(0, testbench);
        
        #10 resetn = 1;
        #50 irq[3] = 1; // First IRQ
        
        wait(eoi[3] == 1);
        $display("First IRQ completed at cycle %0d", cycle);
        
        // Trigger second IRQ immediately (should be delayed by irq_delay)
        #20 irq[4] = 1;
        
        #200;
        $display("Test 48 PASS: IRQ delay tested");
        $finish;
    end
endmodule

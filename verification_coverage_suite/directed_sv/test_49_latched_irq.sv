// Test 49: LATCHED_IRQ parameter - edge-triggered vs level-triggered IRQs
module test_49_latched_irq;
    reg clk = 0;
    reg resetn = 0;
    wire trap;
    wire [31:0] mem_addr;
    reg [31:0] mem_rdata;
    wire mem_valid;
    reg mem_ready = 0;
    wire mem_instr;
    reg [31:0] irq = 0;
    wire [31:0] eoi;
    
    // LATCHED_IRQ = 0x00000000 means all IRQs are level-triggered (not latched)
    picorv32 #(
        .ENABLE_IRQ(1),
        .ENABLE_IRQ_QREGS(1),
        .LATCHED_IRQ(32'h00000000),  // All level-triggered
        .PROGADDR_IRQ(32'h00000100)
    ) cpu (
        .clk(clk), .resetn(resetn), .trap(trap),
        .mem_valid(mem_valid), .mem_instr(mem_instr),
        .mem_ready(mem_ready), .mem_addr(mem_addr),
        .mem_wdata(), .mem_wstrb(), .mem_rdata(mem_rdata),
        .irq(irq), .eoi(eoi)
    );
    
    always #5 clk = ~clk;
    
    initial begin
        $dumpfile(".verifaiws/test_49_latched_irq.vcd");
        $dumpvars(0, test_49_latched_irq);
        
        // Setup
        #10 resetn = 1;
        
        // Provide instructions
        always @(posedge clk) begin
            if (mem_valid && !mem_ready) begin
                mem_ready <= 1;
                if (mem_addr == 32'h00000000) mem_rdata <= 32'h0600000b; // maskirq x0,x0,x0 - unmask
                else if (mem_addr == 32'h00000100) mem_rdata <= 32'h00008067; // ret (jalr x0,x1,0) - IRQ handler
                else mem_rdata <= 32'h00000013; // nop
            end else begin
                mem_ready <= 0;
            end
        end
        
        // Assert level-triggered IRQ and hold it
        #100 irq[5] = 1;
        
        // IRQ should trigger, CPU jumps to handler, returns
        // Since IRQ is still high and level-triggered, it should re-trigger immediately
        #500;
        
        $display("LATCHED_IRQ test completed - level-triggered IRQ behavior");
        $finish;
    end
endmodule

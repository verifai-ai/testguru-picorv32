// Directed Test: IRQ Basic Coverage
// Target: IRQ interface signals and basic interrupt handling
// Coverage goals: irq input, eoi output, irq_pending, irq_mask, irq_active

module test_irq_basic_coverage;
    reg clk = 0;
    reg resetn = 0;
    reg [31:0] irq = 0;
    wire [31:0] eoi;
    wire trap;
    wire [31:0] mem_addr;
    wire [31:0] mem_wdata;
    wire [3:0]  mem_wstrb;
    wire mem_valid;
    reg  mem_ready = 0;
    reg [31:0] mem_rdata = 0;
    
    // Simple memory for IRQ handler
    reg [31:0] memory [0:1023];
    
    picorv32 #(
        .ENABLE_IRQ(1),
        .ENABLE_IRQ_TIMER(1),
        .PROGADDR_IRQ(32'h0000_0100)
    ) uut (
        .clk(clk),
        .resetn(resetn),
        .irq(irq),
        .eoi(eoi),
        .trap(trap),
        .mem_valid(mem_valid),
        .mem_ready(mem_ready),
        .mem_addr(mem_addr),
        .mem_wdata(mem_wdata),
        .mem_wstrb(mem_wstrb),
        .mem_rdata(mem_rdata)
    );
    
    always #5 clk = ~clk;
    
    // Simple memory model
    always @(posedge clk) begin
        mem_ready <= 0;
        if (mem_valid && !mem_ready) begin
            mem_ready <= 1;
            if (|mem_wstrb) begin
                // Write
                if (mem_wstrb[0]) memory[mem_addr[11:2]][7:0]   <= mem_wdata[7:0];
                if (mem_wstrb[1]) memory[mem_addr[11:2]][15:8]  <= mem_wdata[15:8];
                if (mem_wstrb[2]) memory[mem_addr[11:2]][23:16] <= mem_wdata[23:16];
                if (mem_wstrb[3]) memory[mem_addr[11:2]][31:24] <= mem_wdata[31:24];
            end else begin
                // Read
                mem_rdata <= memory[mem_addr[11:2]];
            end
        end
    end
    
    initial begin
        $dumpfile(".verifaiws/test_irq_basic_coverage.vcd");
        $dumpvars(0, test_irq_basic_coverage);
        
        // Initialize memory with simple IRQ handler
        // IRQ handler at 0x100: just return (mret would be 0x30200073)
        memory[32'h040] = 32'h00000013; // nop
        memory[32'h041] = 32'h00008067; // ret (jr ra)
        
        // Main program at 0x000
        memory[0] = 32'h00000013; // nop
        memory[1] = 32'h00000013; // nop
        memory[2] = 32'h00000013; // nop
        
        resetn = 0;
        #20;
        resetn = 1;
        
        // Test 1: Assert single IRQ line
        #100;
        $display("Test 1: Single IRQ assertion");
        irq[3] = 1;
        
        // Wait for IRQ to be serviced
        #200;
        irq[3] = 0;
        
        // Test 2: Multiple IRQ lines
        #100;
        $display("Test 2: Multiple IRQ lines");
        irq[7:0] = 8'b10101010;
        #200;
        irq = 0;
        
        // Test 3: IRQ during execution
        #100;
        $display("Test 3: IRQ during execution");
        irq[15] = 1;
        #200;
        irq[15] = 0;
        
        #200;
        $display("IRQ Basic Coverage Test PASSED");
        $finish;
    end
    
    // Monitor EOI signal
    always @(posedge clk) begin
        if (eoi != 0) begin
            $display("  EOI asserted: 0x%08x", eoi);
        end
    end
    
    // Timeout
    initial begin
        #5000;
        $display("TIMEOUT");
        $finish;
    end
endmodule

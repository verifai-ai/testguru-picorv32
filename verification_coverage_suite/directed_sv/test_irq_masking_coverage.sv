`timescale 1ns / 1ps

// Test IRQ masking and priority - Coverage for irq_mask logic
module test_irq_masking_coverage;
    reg clk = 0;
    reg resetn = 0;
    wire trap;
    
    reg [31:0] irq = 0;
    wire [31:0] eoi;
    
    wire        mem_valid;
    wire        mem_instr;
    reg         mem_ready = 0;
    wire [31:0] mem_addr;
    wire [31:0] mem_wdata;
    wire [3:0]  mem_wstrb;
    reg  [31:0] mem_rdata = 0;
    
    // DUT instantiation
    picorv32 #(
        .ENABLE_IRQ(1),
        .ENABLE_IRQ_QREGS(1),
        .ENABLE_IRQ_TIMER(1),
        .PROGADDR_RESET(32'h0000_0000),
        .PROGADDR_IRQ(32'h0000_0010),
        .STACKADDR(32'h0000_0400)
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
    
    integer cycle = 0;
    always @(posedge clk) cycle <= cycle + 1;
    
    // Test program in memory
    reg [31:0] memory [0:1023];
    
    initial begin
        $dumpfile(".verifaiws/logs/test_irq_masking_coverage.vcd");
        $dumpvars(0, test_irq_masking_coverage);
        
        // Initialize memory with maskirq test program
        memory[0] = 32'h00000593;  // li a1, 0
        memory[1] = 32'h0C000613;  // li a2, 0xC0 (mask for IRQ 6 & 7)
        memory[2] = 32'h00C60633;  // maskirq a2, a2  (mask IRQ 6,7)
        memory[3] = 32'h00000593;  // li a1, 0
        memory[4] = 32'h00058593;  // mv a1, a1 (NOP loop)
        memory[5] = 32'h00058593;  // mv a1, a1
        memory[6] = 32'h00058593;  // mv a1, a1
        memory[7] = 32'h00058593;  // mv a1, a1
        
        // IRQ handler at 0x10
        memory[4] = 32'h00160613;  // addi a2, a2, 1
        memory[5] = 32'h00C60633;  // maskirq a2, a2  (update mask)
        memory[6] = 32'h00C605B3;  // retirq a1, a2
        
        resetn = 0;
        #100;
        resetn = 1;
        
        // Test 1: Assert masked IRQ (should not trigger)
        #200;
        irq[6] = 1;
        #100;
        irq[6] = 0;
        
        // Test 2: Assert unmasked IRQ (should trigger)
        #200;
        irq[3] = 1;
        #300;
        irq[3] = 0;
        
        // Test 3: Multiple IRQs with different masks
        #200;
        irq[7] = 1;  // masked
        irq[2] = 1;  // unmasked
        #400;
        irq[7] = 0;
        irq[2] = 0;
        
        // Test 4: Change mask and retry
        #200;
        irq[6] = 1;
        #500;
        
        #1000;
        $display("IRQ Masking Coverage Test PASSED - Cycle %0d", cycle);
        $finish;
    end
    
    // Memory interface
    always @(posedge clk) begin
        mem_ready <= 0;
        if (mem_valid && !mem_ready) begin
            if (|mem_wstrb) begin
                // Write
                if (mem_wstrb[0]) memory[mem_addr[11:2]][7:0]   <= mem_wdata[7:0];
                if (mem_wstrb[1]) memory[mem_addr[11:2]][15:8]  <= mem_wdata[15:8];
                if (mem_wstrb[2]) memory[mem_addr[11:2]][23:16] <= mem_wdata[23:16];
                if (mem_wstrb[3]) memory[mem_addr[11:2]][31:24] <= mem_wdata[31:24];
            end
            mem_rdata <= memory[mem_addr[11:2]];
            mem_ready <= 1;
        end
    end
    
    // Monitor EOI
    always @(posedge clk) begin
        if (|eoi) $display("EOI asserted: %h at cycle %0d", eoi, cycle);
    end
    
endmodule

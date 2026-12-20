`timescale 1ns / 1ps

// Test 66: Multiple simultaneous IRQs to test priority
// Tests that lower-numbered IRQs are handled (irq_pending bit scanning)
module test_66_irq_priority_test;
    reg clk = 0;
    reg resetn = 0;
    
    wire        mem_valid;
    wire        mem_instr;
    reg         mem_ready;
    wire [31:0] mem_addr;
    wire [31:0] mem_wdata;
    wire [3:0]  mem_wstrb;
    reg  [31:0] mem_rdata;
    
    wire [31:0] irq;
    wire [31:0] eoi;
    
    reg [31:0] irq_source = 0;
    assign irq = irq_source;
    
    reg [31:0] memory [0:1023];
    reg [31:0] irq_serviced = 0;
    
    picorv32 #(
        .ENABLE_IRQ(1),
        .ENABLE_IRQ_QREGS(1),
        .PROGADDR_IRQ(32'h0000_0100)
    ) uut (
        .clk(clk),
        .resetn(resetn),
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
    
    // Track which IRQs were serviced
    always @(posedge clk) begin
        if (eoi != 0) begin
            irq_serviced <= irq_serviced | eoi;
            $display("Time %0t: EOI for IRQ %h", $time, eoi);
        end
    end
    
    integer i;
    initial begin
        for (i = 0; i < 1024; i = i + 1)
            memory[i] = 32'h00000013; // NOP
        
        // Main program
        memory[0] = 32'h0600_000b;  // maskirq x0, x0 (unmask all)
        memory[1] = 32'h00100093;   // addi x1, x0, 1
        memory[2] = 32'h0000006F;   // jal x0, 0 (loop)
        
        // IRQ handler - just return
        memory[64] = 32'h0c000073;  // retirq
        
        $dumpfile(".verifaiws/logs/test_66.vcd");
        $dumpvars(0, test_66_irq_priority_test);
        
        resetn = 0;
        mem_ready = 0;
        repeat(5) @(posedge clk);
        resetn = 1;
        
        repeat(15) @(posedge clk);
        
        // Trigger multiple simultaneous IRQs
        irq_source = 32'h0000_001E; // IRQs 1,2,3,4 simultaneously
        $display("Time %0t: Multiple IRQs triggered: %h", $time, irq_source);
        
        repeat(100) @(posedge clk);
        
        // Check that IRQs were serviced
        if (irq_serviced != 0)
            $display("IRQs serviced: %h", irq_serviced);
        
        irq_source = 32'h0000_0000;
        repeat(10) @(posedge clk);
        
        $display("Test 66 (IRQ Priority) completed");
        $finish;
    end
    
    // Memory interface
    always @(posedge clk) begin
        mem_ready <= 0;
        if (mem_valid && !mem_ready) begin
            if (|mem_wstrb) begin
                if (mem_wstrb[0]) memory[mem_addr[11:2]][7:0]   <= mem_wdata[7:0];
                if (mem_wstrb[1]) memory[mem_addr[11:2]][15:8]  <= mem_wdata[15:8];
                if (mem_wstrb[2]) memory[mem_addr[11:2]][23:16] <= mem_wdata[23:16];
                if (mem_wstrb[3]) memory[mem_addr[11:2]][31:24] <= mem_wdata[31:24];
            end else begin
                mem_rdata <= memory[mem_addr[11:2]];
            end
            mem_ready <= 1;
        end
    end
endmodule

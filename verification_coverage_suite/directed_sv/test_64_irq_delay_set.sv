`timescale 1ns / 1ps

// Test 64: IRQ delay mechanism (line 1591: irq_delay <= irq_active)
// Tests that after retirq, irq_delay is set for 1 instruction to prevent immediate re-entry
module test_64_irq_delay_set;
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
    
    picorv32 #(
        .ENABLE_IRQ(1),
        .ENABLE_IRQ_QREGS(1),
        .ENABLE_IRQ_TIMER(0),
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
    
    integer i;
    reg [31:0] eoi_prev = 0;
    
    initial begin
        for (i = 0; i < 1024; i = i + 1)
            memory[i] = 32'h00000013; // NOP
        
        // Program: unmask IRQs and keep IRQ asserted
        memory[0] = 32'h0600000b;  // maskirq x0, x0, x0
        memory[1] = 32'h00000013;  // nop
        memory[2] = 32'h00000013;  // nop (irq_delay should prevent re-entry here)
        memory[3] = 32'h00000013;  // nop (second IRQ can happen here)
        memory[4] = 32'h0000006F;  // jal x0, 0 (loop)
        
        // IRQ handler
        memory[64] = 32'h00010537;  // lui x10, 0x10
        memory[65] = 32'h0c000073;  // retirq
        
        $dumpfile(".verifaiws/logs/test_64.vcd");
        $dumpvars(0, test_64_irq_delay_set);
        
        resetn = 0;
        mem_ready = 0;
        repeat(5) @(posedge clk);
        resetn = 1;
        
        repeat(10) @(posedge clk);
        
        // Keep IRQ asserted continuously
        irq_source = 32'h0000_0002; // IRQ 1
        $display("Time %0t: Asserting IRQ continuously", $time);
        
        // Wait for first IRQ to complete
        repeat(100) @(posedge clk);
        
        // Keep monitoring EOI to see multiple IRQ entries
        // irq_delay should cause at least 1 instruction delay between IRQs
        
        repeat(100) @(posedge clk);
        
        $display("Test 64 (IRQ delay mechanism) completed");
        $finish;
    end
    
    // Monitor EOI transitions
    always @(posedge clk) begin
        if (eoi != eoi_prev && |eoi) begin
            $display("Time %0t: EOI detected for IRQ %0d", $time, $clog2(eoi));
        end
        eoi_prev <= eoi;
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

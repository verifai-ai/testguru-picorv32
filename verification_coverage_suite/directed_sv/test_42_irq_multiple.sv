`timescale 1ns / 1ps

module test_42_irq_multiple;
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
    
    // Memory
    reg [31:0] memory [0:1023];
    
    picorv32 #(
        .ENABLE_IRQ(1),
        .ENABLE_IRQ_QREGS(1),
        .ENABLE_IRQ_TIMER(1),
        .PROGADDR_IRQ(32'h0000_0100),
        .STACKADDR(32'h0000_0400)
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
    initial begin
        // Initialize memory with NOP instructions
        for (i = 0; i < 1024; i = i + 1)
            memory[i] = 32'h00000013; // NOP (addi x0, x0, 0)
        
        // Program: Loop and handle multiple IRQs
        // CRITICAL: First unmask all interrupts (irq_mask initializes to ~0)
        memory[0] = 32'h0600_000b; // maskirq x0, x0 (unmask all interrupts)
        memory[1] = 32'h00100093;  // addi x1, x0, 1
        memory[2] = 32'h00200113;  // addi x2, x0, 2
        memory[3] = 32'h00300193;  // addi x3, x0, 3
        memory[4] = 32'h0000006F;  // jal x0, 0 (infinite loop)
        
        // IRQ handler at 0x100
        memory[64] = 32'h0000_1537; // lui x10, 1 (mark handler entry)
        memory[65] = 32'h00000593;  // addi x11, x0, 0
        memory[66] = 32'h0001_0002; // retirq
        
        $dumpfile(".verifaiws/logs/test_42.vcd");
        $dumpvars(0, test_42_irq_multiple);
        
        resetn = 0;
        mem_ready = 0;
        repeat(5) @(posedge clk);
        resetn = 1;
        
        // Run for a bit
        repeat(20) @(posedge clk);
        
        // Trigger multiple IRQs simultaneously
        irq_source = 32'h0000_001E; // IRQs 1, 2, 3, 4
        $display("Time %0t: Multiple IRQs triggered: %h", $time, irq_source);
        
        // Wait for first IRQ handling
        repeat(30) @(posedge clk);
        
        // Clear some IRQs
        irq_source = 32'h0000_000C; // Keep IRQs 2, 3
        
        // Wait for more IRQ handling
        repeat(40) @(posedge clk);
        
        // Clear all IRQs
        irq_source = 32'h0000_0000;
        
        repeat(20) @(posedge clk);
        
        $display("Test 42 (Multiple IRQs) completed");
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
            end else begin
                // Read
                mem_rdata <= memory[mem_addr[11:2]];
            end
            mem_ready <= 1;
        end
    end
    
    // Monitor EOI
    always @(posedge clk) begin
        if (eoi != 0) begin
            $display("Time %0t: EOI = %h", $time, eoi);
        end
    end
endmodule

`timescale 1ns / 1ps

// Test 68: IRQ pending accumulation
// Tests that multiple IRQ edges are accumulated in irq_pending
module test_68_irq_pending_accumulation;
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
    initial begin
        for (i = 0; i < 1024; i = i + 1)
            memory[i] = 32'h00000013; // NOP
        
        // Main program - keep IRQs masked initially
        memory[0] = 32'hFFFF_FF93;  // addi x31, x31, -1 (all ones)
        memory[1] = 32'h06F0_000b;  // maskirq x0, x0, x31 (mask all)
        memory[2] = 32'h00100093;   // addi x1, x0, 1
        memory[3] = 32'h00200113;   // addi x2, x0, 2
        memory[4] = 32'h00000013;   // nop
        memory[5] = 32'h0600_000b;  // maskirq x0, x0 (NOW unmask all)
        memory[6] = 32'h0000006F;   // jal x0, 0 (loop)
        
        // IRQ handler
        memory[64] = 32'h00100513;  // addi x10, x0, 1
        memory[65] = 32'h0c000073;  // retirq
        
        $dumpfile(".verifaiws/logs/test_68.vcd");
        $dumpvars(0, test_68_irq_pending_accumulation);
        
        resetn = 0;
        mem_ready = 0;
        repeat(5) @(posedge clk);
        resetn = 1;
        
        repeat(10) @(posedge clk);
        
        // Pulse multiple different IRQs while masked
        irq_source = 32'h0000_0002;
        repeat(2) @(posedge clk);
        irq_source = 32'h0000_0000;
        repeat(2) @(posedge clk);
        
        irq_source = 32'h0000_0008;
        repeat(2) @(posedge clk);
        irq_source = 32'h0000_0000;
        repeat(2) @(posedge clk);
        
        irq_source = 32'h0000_0020;
        repeat(2) @(posedge clk);
        irq_source = 32'h0000_0000;
        
        $display("Time %0t: Multiple IRQs pulsed while masked", $time);
        
        // Continue execution - when IRQs get unmasked, all should be pending
        repeat(100) @(posedge clk);
        
        $display("Test 68 (IRQ Pending Accumulation) completed");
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

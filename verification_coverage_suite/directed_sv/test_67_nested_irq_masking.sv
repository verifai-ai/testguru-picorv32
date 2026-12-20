`timescale 1ns / 1ps

// Test 67: Nested IRQ with masking updates
// Tests irq_mask changes during IRQ handling
module test_67_nested_irq_masking;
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
        
        // Main program
        memory[0] = 32'h0600_000b;  // maskirq x0, x0 (unmask all)
        memory[1] = 32'h00100093;   // addi x1, x0, 1
        memory[2] = 32'h0000006F;   // jal x0, 0 (loop)
        
        // IRQ handler - modifies mask to enable nested IRQs
        memory[64] = 32'h00000513;  // addi x10, x0, 0
        memory[65] = 32'h00100593;  // addi x11, x0, 1
        memory[66] = 32'h0650_060b; // maskirq x12, x10, x11 (unmask within handler)
        memory[67] = 32'h00200613;  // addi x12, x0, 2
        memory[68] = 32'h00300693;  // addi x13, x0, 3
        memory[69] = 32'h00000013;  // nop
        memory[70] = 32'h00000013;  // nop
        memory[71] = 32'h0c000073;  // retirq
        
        $dumpfile(".verifaiws/logs/test_67.vcd");
        $dumpvars(0, test_67_nested_irq_masking);
        
        resetn = 0;
        mem_ready = 0;
        repeat(5) @(posedge clk);
        resetn = 1;
        
        repeat(15) @(posedge clk);
        
        // Trigger first IRQ
        irq_source = 32'h0000_0004; // IRQ 2
        $display("Time %0t: First IRQ triggered", $time);
        
        repeat(20) @(posedge clk);
        
        // Trigger second IRQ while first is being handled
        irq_source = 32'h0000_000C; // IRQs 2,3
        $display("Time %0t: Second IRQ triggered (potential nested)", $time);
        
        repeat(80) @(posedge clk);
        
        irq_source = 32'h0000_0000;
        repeat(10) @(posedge clk);
        
        $display("Test 67 (Nested IRQ Masking) completed");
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

`timescale 1ns / 1ps

// Test 63: IRQ state machine transitions (irq_state 00->01->10->00)
// Tests lines 1570-1578: irq_state transitions and latched_rd assignment
module test_63_irq_state_machine;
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
    
    initial begin
        for (i = 0; i < 1024; i = i + 1)
            memory[i] = 32'h00000013; // NOP
        
        // Main program: unmask IRQs and loop
        memory[0] = 32'h0600000b;  // maskirq x0, x0, x0
        memory[1] = 32'h00000013;  // nop
        memory[2] = 32'h00000013;  // nop
        memory[3] = 32'h0000006F;  // jal x0, 0 (loop)
        
        // IRQ handler - execute several instructions to observe state
        memory[64] = 32'h00010537;  // lui x10, 0x10
        memory[65] = 32'h00150593;  // addi x11, x10, 1
        memory[66] = 32'h00258613;  // addi x12, x11, 2
        memory[67] = 32'h0c000073;  // retirq
        
        $dumpfile(".verifaiws/logs/test_63.vcd");
        $dumpvars(0, test_63_irq_state_machine);
        
        resetn = 0;
        mem_ready = 0;
        repeat(5) @(posedge clk);
        resetn = 1;
        
        repeat(10) @(posedge clk);
        
        // Trigger IRQ to observe state machine transitions
        irq_source = 32'h0000_0008; // IRQ 3
        $display("Time %0t: Triggering IRQ to test state machine", $time);
        
        // The IRQ state machine goes through:
        // irq_state == 2'b00 -> 2'b01 (save q1/x3)
        // irq_state == 2'b01 -> 2'b10 (save q2/x4)
        // irq_state == 2'b10 -> 2'b00 (jump to handler)
        repeat(50) @(posedge clk);
        
        irq_source = 32'h0000_0000;
        
        // Wait for handler completion
        repeat(30) @(posedge clk);
        
        // Trigger second IRQ to test state machine again
        irq_source = 32'h0000_0010; // IRQ 4
        $display("Time %0t: Triggering second IRQ", $time);
        
        repeat(50) @(posedge clk);
        
        irq_source = 32'h0000_0000;
        repeat(20) @(posedge clk);
        
        $display("Test 63 (IRQ state machine) completed");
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

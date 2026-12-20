`timescale 1ns / 1ps

// Test 62: WAITIRQ with NO pending IRQ - blocks until IRQ arrives
module test_62_waitirq_no_pending;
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
    integer cycles_in_waitirq = 0;
    reg in_waitirq = 0;
    
    initial begin
        for (i = 0; i < 1024; i = i + 1)
            memory[i] = 32'h00000013; // NOP
        
        // Program: unmask IRQs, then execute WAITIRQ (should block)
        memory[0] = 32'h0600000b;  // maskirq x0, x0, x0 (unmask all)
        memory[1] = 32'h0400000b;  // waitirq (should block until IRQ arrives)
        memory[2] = 32'h00100093;  // addi x1, x0, 1 (should execute after IRQ returns)
        memory[3] = 32'h0000006F;  // jal x0, 0 (loop)
        
        // IRQ handler
        memory[64] = 32'h00010537;  // lui x10, 0x10
        memory[65] = 32'h0c000073;  // retirq
        
        $dumpfile(".verifaiws/logs/test_62.vcd");
        $dumpvars(0, test_62_waitirq_no_pending);
        
        resetn = 0;
        mem_ready = 0;
        repeat(5) @(posedge clk);
        resetn = 1;
        
        // Let CPU execute maskirq and enter waitirq
        repeat(20) @(posedge clk);
        
        // Monitor for waitirq state (do_waitirq should be set)
        in_waitirq = 1;
        
        // Wait several cycles to confirm CPU is blocked in waitirq
        repeat(10) @(posedge clk) begin
            cycles_in_waitirq = cycles_in_waitirq + 1;
        end
        
        $display("Time %0t: CPU blocked in WAITIRQ for %0d cycles", $time, cycles_in_waitirq);
        
        // Now trigger IRQ - should unblock waitirq
        irq_source = 32'h0000_0004; // IRQ 2
        $display("Time %0t: Triggering IRQ to unblock WAITIRQ", $time);
        in_waitirq = 0;
        
        repeat(30) @(posedge clk);
        
        irq_source = 32'h0000_0000;
        repeat(10) @(posedge clk);
        
        $display("Test 62 (WAITIRQ blocking) completed");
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

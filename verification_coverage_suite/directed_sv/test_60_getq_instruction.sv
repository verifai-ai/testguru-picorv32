`timescale 1ns / 1ps

// Test 60: GETQ instruction execution (lines 1682-1689)
// Tests getq instruction that reads from Q registers
module test_60_getq_instruction;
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
        for (i = 0; i < 1024; i = i + 1)
            memory[i] = 32'h00000013; // NOP
        
        // Main program: Test getq from multiple Q registers
        memory[0] = 32'h0600_000b;  // maskirq x0, x0 (unmask all)
        memory[1] = 32'h0020_000B;  // getq x1, q0 (read Q0)
        memory[2] = 32'h0040_010B;  // getq x2, q1 (read Q1)
        memory[3] = 32'h0060_018B;  // getq x3, q2 (read Q2)
        memory[4] = 32'h0080_020B;  // getq x4, q3 (read Q3)
        memory[5] = 32'h0000006F;   // jal x0, 0 (loop)
        
        // IRQ handler at 0x100 - will save to Q regs
        memory[64] = 32'h0020_800B; // setq q0, x1 (save x1)
        memory[65] = 32'h0040_900B; // setq q1, x2 (save x2)
        memory[66] = 32'h0001_0002; // retirq
        
        $dumpfile(".verifaiws/logs/test_60.vcd");
        $dumpvars(0, test_60_getq_instruction);
        
        resetn = 0;
        mem_ready = 0;
        repeat(5) @(posedge clk);
        resetn = 1;
        
        repeat(20) @(posedge clk);
        
        // Trigger IRQ to populate Q registers
        irq_source = 32'h0000_0004; // IRQ 2
        repeat(30) @(posedge clk);
        
        irq_source = 32'h0000_0000;
        
        // Now getq instructions should read saved values
        repeat(30) @(posedge clk);
        
        $display("Test 60 (GETQ instruction) completed");
        $finish;
    end
    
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

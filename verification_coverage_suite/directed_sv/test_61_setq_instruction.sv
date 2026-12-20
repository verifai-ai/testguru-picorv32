`timescale 1ns / 1ps

// Test 61: SETQ instruction - store to Q registers (lines 1690-1698)
module test_61_setq_instruction;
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
            memory[i] = 32'h00000013;
        
        // Test SETQ to different Q registers (q0, q1, q2, q3)
        memory[0] = 32'h06000_00b;  // maskirq x0, x0
        memory[1] = 32'h00100093;   // addi x1, x0, 1
        memory[2] = 32'h00200113;   // addi x2, x0, 2
        memory[3] = 32'h00300193;   // addi x3, x0, 3
        memory[4] = 32'h00400213;   // addi x4, x0, 4
        memory[5] = 32'h0020800b;   // setq q0, x1
        memory[6] = 32'h0021000b;   // setq q1, x2
        memory[7] = 32'h0021800b;   // setq q2, x3
        memory[8] = 32'h0022000b;   // setq q3, x4
        memory[9] = 32'h00000013;   // nop
        memory[10] = 32'h0000006f;  // jal x0, 0 (loop)
        
        // IRQ handler - read Q registers to verify setq worked
        memory[64] = 32'h0020000b;  // getq x5, q0
        memory[65] = 32'h00208_0b;  // getq x6, q1
        memory[66] = 32'h0021000b;  // getq x7, q2
        memory[67] = 32'h0021800b;  // getq x8, q3
        memory[68] = 32'h00010002;  // retirq
        
        $dumpfile(".verifaiws/logs/test_61.vcd");
        $dumpvars(0, test_61_setq_instruction);
        
        resetn = 0;
        mem_ready = 0;
        repeat(5) @(posedge clk);
        resetn = 1;
        
        repeat(50) @(posedge clk);
        
        irq_source = 32'h0000_0002;
        $display("Time %0t: IRQ triggered to verify SETQ results", $time);
        
        repeat(50) @(posedge clk);
        
        irq_source = 32'h0000_0000;
        repeat(10) @(posedge clk);
        
        $display("Test 61 (SETQ instruction) completed");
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

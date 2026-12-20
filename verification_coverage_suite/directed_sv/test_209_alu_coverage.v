// Test 209: ALU Edge Cases and Remaining Operations
// Target: ALU unit coverage gaps (need 9 more lines to reach 80%)

`timescale 1 ns / 1 ps

module testbench;
    reg clk = 1;
    reg resetn = 0;
    wire trap;

    wire        mem_valid;
    wire        mem_instr;
    reg         mem_ready;
    wire [31:0] mem_addr;
    wire [31:0] mem_wdata;
    wire [3:0]  mem_wstrb;
    reg  [31:0] mem_rdata;

    picorv32 #(
        .ENABLE_COUNTERS(1),
        .ENABLE_MUL(1),
        .ENABLE_DIV(1),
        .BARREL_SHIFTER(1)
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
        .mem_rdata(mem_rdata)
    );

    always #5 clk = ~clk;

    reg [31:0] memory [0:255];

    initial begin
        $dumpfile(".verifaiws/test_209.vcd");
        $dumpvars(0, testbench);

        // Initialize program with ALU edge cases
        // SLTU with max values
        memory[0] = 32'h00000537; // lui x10, 0
        memory[1] = 32'hfff50513; // addi x10, x10, -1 (x10 = 0xffffffff)
        memory[2] = 32'h00000593; // addi x11, x0, 0
        memory[3] = 32'h00b53633; // sltu x12, x10, x11
        
        // SLT with negative numbers
        memory[4] = 32'hfff00613; // addi x12, x0, -1
        memory[5] = 32'h00100693; // addi x13, x0, 1
        memory[6] = 32'h00d62733; // slt x14, x12, x13
        
        // SLTIU edge case
        memory[7] = 32'h00153793; // sltiu x15, x10, 1
        
        // XOR with same operands (should be 0)
        memory[8] = 32'h00a54833; // xor x16, x10, x10
        
        // OR with all 1s
        memory[9] = 32'h00a5e8b3; // or x17, x11, x10
        
        // AND with 0
        memory[10] = 32'h00b5f933; // and x18, x11, x11
        
        // ANDI, ORI, XORI edge cases
        memory[11] = 32'h7ff57993; // andi x19, x10, 0x7ff
        memory[12] = 32'h7ff5ea13; // ori x20, x11, 0x7ff
        memory[13] = 32'h7ff54a93; // xori x21, x10, 0x7ff
        
        // Multiplication edge cases (if enabled)
        memory[14] = 32'h02a58b33; // mul x22, x11, x10
        memory[15] = 32'h02a59b33; // mulh x22, x11, x10
        memory[16] = 32'h02a5ab33; // mulhsu x22, x11, x10
        memory[17] = 32'h02a5bb33; // mulhu x22, x11, x10
        
        // Division by zero (if enabled)
        memory[18] = 32'h02b54bb3; // div x23, x10, x11
        memory[19] = 32'h02b55bb3; // divu x23, x10, x11
        memory[20] = 32'h02b56c33; // rem x24, x10, x11
        memory[21] = 32'h02b57c33; // remu x24, x10, x11
        
        // More shift edge cases
        memory[22] = 32'h01f51cb3; // sll x25, x10, 31
        memory[23] = 32'h01f55d33; // srl x26, x10, 31
        memory[24] = 32'h41f55d33; // sra x26, x10, 31
        
        memory[25] = 32'h00000013; // nop
        memory[26] = 32'h00000013; // nop

        resetn = 0;
        mem_ready = 0;
        #20;
        resetn = 1;

        repeat (10000) @(posedge clk) begin
            mem_ready <= 0;
            if (mem_valid && !mem_ready) begin
                if (mem_instr || mem_wstrb == 0) begin
                    mem_rdata <= memory[mem_addr >> 2];
                    mem_ready <= 1;
                end else begin
                    if (mem_wstrb[0]) memory[mem_addr >> 2][7:0] <= mem_wdata[7:0];
                    if (mem_wstrb[1]) memory[mem_addr >> 2][15:8] <= mem_wdata[15:8];
                    if (mem_wstrb[2]) memory[mem_addr >> 2][23:16] <= mem_wdata[23:16];
                    if (mem_wstrb[3]) memory[mem_addr >> 2][31:24] <= mem_wdata[31:24];
                    mem_ready <= 1;
                end
            end
        end

        $display("Test 209: ALU edge cases completed");
        $finish;
    end
endmodule

// Directed test for branch instructions (BEQ, BNE, BLT, BGE, BLTU, BGEU)
// Exercises the branch logic and control flow paths

`timescale 1 ns / 1 ps

module testbench;
    reg clk = 1;
    reg resetn = 0;
    always #5 clk = ~clk;

    wire trap;
    reg [31:0] instr_data;
    reg instr_ready = 0;
    wire instr_valid;
    wire [31:0] instr_addr;
    
    reg [31:0] mem_rdata = 0;
    reg mem_ready = 0;
    wire mem_valid;
    wire mem_instr;
    wire [31:0] mem_addr;
    wire [31:0] mem_wdata;
    wire [3:0] mem_wstrb;

    picorv32 #(
        .ENABLE_COUNTERS(1),
        .ENABLE_REGS_16_31(1),
        .ENABLE_REGS_DUALPORT(0)
    ) uut (
        .clk(clk),
        .resetn(resetn),
        .trap(trap),
        .mem_valid(mem_valid),
        .mem_instr(mem_instr),
        .mem_addr(mem_addr),
        .mem_wdata(mem_wdata),
        .mem_wstrb(mem_wstrb),
        .mem_rdata(mem_rdata),
        .mem_ready(mem_ready)
    );

    task provide_instr;
        input [31:0] instr;
        begin
            wait(mem_valid && mem_instr);
            mem_rdata = instr;
            #10;
            mem_ready = 1;
            #10;
            mem_ready = 0;
        end
    endtask

    task provide_data;
        input [31:0] data;
        begin
            wait(mem_valid && !mem_instr);
            mem_rdata = data;
            #10;
            mem_ready = 1;
            #10;
            mem_ready = 0;
        end
    endtask

    initial begin
        $dumpfile("test_204_branches.vcd");
        $dumpvars(0, testbench);

        // Reset
        repeat (5) @(posedge clk);
        resetn <= 1;

        // === Test BEQ (Branch if Equal) ===
        // x1 = 10, x2 = 10
        provide_instr(32'h00a00093); // addi x1, x0, 10
        provide_instr(32'h00a00113); // addi x2, x0, 10
        // BEQ x1, x2, +8 (should branch)
        provide_instr(32'h00208463); // beq x1, x2, 8
        provide_instr(32'h00100193); // addi x3, x0, 1 (should be skipped)
        provide_instr(32'h00200193); // addi x3, x0, 2 (branch target)
        
        // === Test BEQ (not taken) ===
        // x1 = 10, x2 = 5
        provide_instr(32'h00500113); // addi x2, x0, 5
        provide_instr(32'h00208463); // beq x1, x2, 8 (should not branch)
        provide_instr(32'h00300193); // addi x3, x0, 3 (should execute)

        // === Test BNE (Branch if Not Equal) ===
        provide_instr(32'h00209463); // bne x1, x2, 8 (should branch, 10 != 5)
        provide_instr(32'h00400193); // addi x3, x0, 4 (should be skipped)
        provide_instr(32'h00500193); // addi x3, x0, 5 (branch target)

        // === Test BLT (Branch if Less Than, signed) ===
        // x1 = -5 (0xFFFFFFFB), x2 = 10
        provide_instr(32'hffb00093); // addi x1, x0, -5
        provide_instr(32'h00a00113); // addi x2, x0, 10
        provide_instr(32'h0020c463); // blt x1, x2, 8 (should branch, -5 < 10)
        provide_instr(32'h00600193); // addi x3, x0, 6 (should be skipped)
        provide_instr(32'h00700193); // addi x3, x0, 7 (branch target)

        // === Test BGE (Branch if Greater or Equal, signed) ===
        // x1 = 10, x2 = -5
        provide_instr(32'h00a00093); // addi x1, x0, 10
        provide_instr(32'hffb00113); // addi x2, x0, -5
        provide_instr(32'h0020d463); // bge x1, x2, 8 (should branch, 10 >= -5)
        provide_instr(32'h00800193); // addi x3, x0, 8 (should be skipped)
        provide_instr(32'h00900193); // addi x3, x0, 9 (branch target)

        // === Test BLTU (Branch if Less Than, unsigned) ===
        // x1 = 5, x2 = 10
        provide_instr(32'h00500093); // addi x1, x0, 5
        provide_instr(32'h00a00113); // addi x2, x0, 10
        provide_instr(32'h0020e463); // bltu x1, x2, 8 (should branch, 5 < 10)
        provide_instr(32'h00a00193); // addi x3, x0, 10 (should be skipped)
        provide_instr(32'h00b00193); // addi x3, x0, 11 (branch target)

        // === Test BGEU (Branch if Greater or Equal, unsigned) ===
        // x1 = 10, x2 = 5
        provide_instr(32'h00a00093); // addi x1, x0, 10
        provide_instr(32'h00500113); // addi x2, x0, 5
        provide_instr(32'h0020f463); // bgeu x1, x2, 8 (should branch, 10 >= 5)
        provide_instr(32'h00c00193); // addi x3, x0, 12 (should be skipped)
        provide_instr(32'h00d00193); // addi x3, x0, 13 (branch target)

        // === Test backward branch ===
        provide_instr(32'h00100213); // addi x4, x0, 1
        provide_instr(32'h00120213); // addi x4, x4, 1  (loop body)
        provide_instr(32'h00a00293); // addi x5, x0, 10 (loop limit)
        provide_instr(32'hfe524ce3); // blt x4, x5, -8 (branch back if x4 < 10)

        repeat (20) @(posedge clk);
        $display("Branch test completed");
        $finish;
    end

    initial begin
        #10000;
        $display("TIMEOUT");
        $finish;
    end
endmodule

`timescale 1 ns / 1 ps

module test_207_traps_csr;
    reg clk = 1;
    reg resetn = 0;
    wire trap;

    wire mem_valid;
    wire mem_instr;
    reg mem_ready;
    wire [31:0] mem_addr;
    wire [31:0] mem_wdata;
    wire [3:0] mem_wstrb;
    reg [31:0] mem_rdata;

    // Instantiate PicoRV32
    picorv32 #(
        .ENABLE_COUNTERS(1),
        .ENABLE_COUNTERS64(1),
        .ENABLE_REGS_16_31(1),
        .ENABLE_REGS_DUALPORT(0),
        .LATCHED_MEM_RDATA(0),
        .TWO_STAGE_SHIFT(0),
        .BARREL_SHIFTER(0),
        .TWO_CYCLE_COMPARE(0),
        .TWO_CYCLE_ALU(0),
        .CATCH_MISALIGN(1),
        .CATCH_ILLINSN(1),
        .ENABLE_PCPI(0),
        .ENABLE_MUL(0),
        .ENABLE_FAST_MUL(0),
        .ENABLE_DIV(0),
        .ENABLE_IRQ(1),
        .ENABLE_IRQ_QREGS(1),
        .ENABLE_IRQ_TIMER(1),
        .ENABLE_TRACE(0),
        .REGS_INIT_ZERO(0),
        .MASKED_IRQ(32'h 0000_0000),
        .LATCHED_IRQ(32'h ffff_ffff),
        .PROGADDR_RESET(32'h 0000_0000),
        .PROGADDR_IRQ(32'h 0000_0010),
        .STACKADDR(32'h 0000_0400)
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

    // Clock generation
    always #5 clk = ~clk;

    // Task to provide instruction
    task provide_instr;
        input [31:0] instr;
        begin
            @(posedge clk);
            while (!mem_valid || !mem_instr) @(posedge clk);
            mem_rdata = instr;
            mem_ready = 1;
            @(posedge clk);
            mem_ready = 0;
            mem_rdata = 32'hxxxxxxxx;
        end
    endtask

    // Task to provide data
    task provide_data;
        input [31:0] data;
        begin
            @(posedge clk);
            while (!mem_valid || mem_instr) @(posedge clk);
            mem_rdata = data;
            mem_ready = 1;
            @(posedge clk);
            mem_ready = 0;
            mem_rdata = 32'hxxxxxxxx;
        end
    endtask

    // Main test
    initial begin
        $dumpfile(".verifaiws/test_207_traps_csr.vcd");
        $dumpvars(0, test_207_traps_csr);

        // Reset
        repeat (5) @(posedge clk);
        resetn = 1;

        // Test 1: CSRRW - read/write cycle counter low
        provide_instr(32'h c0002573); // csrrw x10, cycle, x0
        
        // Test 2: CSRRS - read and set bits in cycleh
        provide_instr(32'h c80025f3); // csrrs x11, cycleh, x0
        
        // Test 3: CSRRC - read and clear bits
        provide_instr(32'h c0003673); // csrrc x12, cycle, x0
        
        // Test 4: CSRRWI - write immediate to CSR
        provide_instr(32'h c00ad573); // csrrwi x10, cycle, 21
        
        // Test 5: CSRRSI - set bits immediate
        provide_instr(32'h c005e5f3); // csrrsi x11, cycle, 11
        
        // Test 6: CSRRCI - clear bits immediate
        provide_instr(32'h c0077673); // csrrci x12, cycle, 14
        
        // Test 7: Load instruction to x1 for misaligned jump
        provide_instr(32'h 00300093); // addi x1, x0, 3 (misaligned address)
        
        // Test 8: JALR to misaligned address (should trap if CATCH_MISALIGN enabled)
        provide_instr(32'h 000080e7); // jalr x1, 0(x1)
        
        // If trap occurred, provide a safe instruction
        if (trap) begin
            $display("Trap detected for misaligned jump");
            provide_instr(32'h 00000013); // nop
        end
        
        // Test 9: Illegal instruction (invalid opcode)
        provide_instr(32'h 0000000b); // Illegal instruction
        
        if (trap) begin
            $display("Trap detected for illegal instruction");
            provide_instr(32'h 00000013); // nop
        end
        
        // Test 10: Misaligned load (address not aligned)
        provide_instr(32'h 00100093); // addi x1, x0, 1 (misaligned)
        provide_instr(32'h 0000a503); // lw x10, 0(x1) - misaligned
        
        if (trap) begin
            $display("Trap detected for misaligned load");
            provide_instr(32'h 00000013); // nop
        end
        
        // Test 11: Misaligned store
        provide_instr(32'h 00300093); // addi x1, x0, 3 (misaligned)
        provide_instr(32'h 00a0a023); // sw x10, 0(x1) - misaligned
        
        if (trap) begin
            $display("Trap detected for misaligned store");
            provide_instr(32'h 00000013); // nop
        end

        // Test 12: Read time counter low
        provide_instr(32'h c0102573); // csrrw x10, time, x0
        
        // Test 13: Read time counter high
        provide_instr(32'h c81025f3); // csrrs x11, timeh, x0
        
        // Test 14: Read instret (instructions retired) low
        provide_instr(32'h c0202673); // csrrc x12, instret, x0
        
        // Test 15: Read instreth (instructions retired) high
        provide_instr(32'h c83026f3); // csrrc x13, instreth, x0

        // Finish
        repeat (10) @(posedge clk);
        $display("Test 207 (Traps and CSR) completed");
        $finish;
    end

    // Timeout
    initial begin
        repeat (1000) @(posedge clk);
        $display("TIMEOUT");
        $finish;
    end
endmodule

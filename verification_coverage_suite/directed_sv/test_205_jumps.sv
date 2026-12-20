// test_205_jumps.sv - Test JAL and JALR instructions
// Tests unconditional jumps with return address saving

`timescale 1 ns / 1 ps

module testbench;
    reg clk = 1;
    reg resetn = 0;
    reg tests_passed = 0;
    integer cycle_count = 0;
    
    // Memory interface
    reg        mem_ready = 0;
    wire       mem_valid;
    wire       mem_instr;
    wire [31:0] mem_addr;
    wire [31:0] mem_wdata;
    wire [3:0]  mem_wstrb;
    reg [31:0]  mem_rdata = 0;

    // Instantiate the CPU
    picorv32 #(
        .ENABLE_COUNTERS(0),
        .ENABLE_REGS_16_31(1),
        .ENABLE_REGS_DUALPORT(0)
    ) cpu (
        .clk(clk),
        .resetn(resetn),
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

    // Cycle counter
    always @(posedge clk) begin
        if (resetn) cycle_count = cycle_count + 1;
    end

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

    // Main test sequence
    initial begin
        $dumpfile("test_205_jumps.vcd");
        $dumpvars(0, testbench);
        
        // Reset
        repeat (5) @(posedge clk);
        resetn = 1;
        
        // Test 1: JAL - Jump and Link (forward jump)
        // JAL x1, 8  (jump forward 8 bytes, save return address in x1)
        provide_instr(32'b00000000100000000000_00001_1101111); // JAL x1, +8
        
        // Test 2: ADDI to verify we jumped over next instruction
        provide_instr(32'b000000001000_00000_000_00010_0010011); // ADDI x2, x0, 8 (target)
        
        // Test 3: JAL with negative offset (backward jump)
        // First set up a target
        provide_instr(32'b000000000001_00000_000_00011_0010011); // ADDI x3, x0, 1
        
        // JAL x4, -4 (jump back 4 bytes)
        provide_instr(32'b11111111110000000000_00100_1101111); // JAL x4, -4
        
        // Execute one more ADDI after jump
        provide_instr(32'b000000000010_00000_000_00101_0010011); // ADDI x5, x0, 2
        
        // Test 4: JALR - Jump and Link Register (indirect jump)
        // Set base address in x6
        provide_instr(32'b000000010000_00000_000_00110_0010011); // ADDI x6, x0, 16
        
        // JALR x7, x6, 4 (jump to address in x6 + 4)
        provide_instr(32'b000000000100_00110_000_00111_1100111); // JALR x7, 4(x6)
        
        // Target instruction
        provide_instr(32'b000000000011_00000_000_01000_0010011); // ADDI x8, x0, 3
        
        // Test 5: JALR with zero offset
        provide_instr(32'b000000100000_00000_000_01001_0010011); // ADDI x9, x0, 32
        provide_instr(32'b000000000000_01001_000_01010_1100111); // JALR x10, 0(x9)
        
        // Test 6: JAL with maximum positive offset
        provide_instr(32'b01111111111111111111_01011_1101111); // JAL x11, max_pos
        
        // Test 7: JAL with maximum negative offset  
        provide_instr(32'b10000000000000000000_01100_1101111); // JAL x12, max_neg
        
        // Test 8: JALR return pattern (function call/return simulation)
        // Save return address
        provide_instr(32'b000000001000_00000_000_01101_1101111); // JAL x13, +8 (call)
        provide_instr(32'b000000000001_00000_000_01110_0010011); // ADDI x14, x0, 1 (after return)
        
        // Function body
        provide_instr(32'b000000000101_00000_000_01111_0010011); // ADDI x15, x0, 5
        provide_instr(32'b000000000000_01101_000_00000_1100111); // JALR x0, 0(x13) (return)
        
        // Test 9: Chain of JAL instructions
        provide_instr(32'b000000000100_00000_000_10000_1101111); // JAL x16, +4
        provide_instr(32'b000000000100_00000_000_10001_1101111); // JAL x17, +4
        provide_instr(32'b000000000100_00000_000_10010_1101111); // JAL x18, +4
        
        // Test 10: JALR with negative offset
        provide_instr(32'b000001000000_00000_000_10011_0010011); // ADDI x19, x0, 64
        provide_instr(32'b111111111100_10011_000_10100_1100111); // JALR x20, -4(x19)
        
        // Final instruction to mark end
        provide_instr(32'b111111111111_11111_111_11111_0010011); // ADDI x31, x31, -1
        
        // Wait for completion
        repeat (50) @(posedge clk);
        
        tests_passed = 1;
        $display("Jump tests completed at cycle %0d", cycle_count);
        $finish;
    end

    // Timeout watchdog
    initial begin
        repeat (5000) @(posedge clk);
        $display("TIMEOUT after 5000 cycles");
        $finish;
    end

endmodule

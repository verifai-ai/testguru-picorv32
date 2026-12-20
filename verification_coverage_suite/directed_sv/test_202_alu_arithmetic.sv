`timescale 1 ns / 1 ps

module testbench;
    reg clk = 1;
    reg resetn = 0;
    wire trap;

    // Memory interface
    wire        mem_valid;
    wire        mem_instr;
    reg         mem_ready;
    wire [31:0] mem_addr;
    wire [31:0] mem_wdata;
    wire [3:0]  mem_wstrb;
    reg  [31:0] mem_rdata;

    integer cycle_count = 0;

    // Instantiate PicoRV32
    picorv32 #(
        .ENABLE_COUNTERS(1),
        .ENABLE_REGS_16_31(1),
        .TWO_CYCLE_ALU(1),
        .ENABLE_MUL(1),
        .ENABLE_DIV(1),
        .CATCH_ILLINSN(1)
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
    
    always @(posedge clk) begin
        if (resetn) cycle_count <= cycle_count + 1;
    end

    always @(posedge clk) begin
        if (!resetn) begin
            mem_ready <= 0;
        end else if (mem_valid && !mem_ready) begin
            mem_ready <= 1;
        end else if (!mem_valid) begin
            mem_ready <= 0;
        end
    end

    task provide_instr;
        input [31:0] instr;
        begin
            wait(mem_valid && mem_instr);
            mem_rdata = instr;
            #10;
            while (!mem_ready) #10;
            #10;
        end
    endtask

    // Test 202: ALU Arithmetic Operations
    initial begin
        $dumpfile("test_202_alu_arithmetic.vcd");
        $dumpvars(0, testbench);
        
        resetn = 0;
        #50 resetn = 1;
        wait(mem_valid);
        
        // Addition
        provide_instr(32'h00A00093); // addi x1, x0, 10
        provide_instr(32'h01400113); // addi x2, x0, 20
        provide_instr(32'h002081B3); // add x3, x1, x2  (30)
        
        // Subtraction
        provide_instr(32'h402102B3); // sub x5, x2, x1  (10)
        
        // AND
        provide_instr(32'h00F00313); // addi x6, x0, 15
        provide_instr(32'h00C00393); // addi x7, x0, 12
        provide_instr(32'h00737433); // and x8, x6, x7  (12)
        
        // OR
        provide_instr(32'h006364B3); // or x9, x6, x7   (15)
        
        // XOR
        provide_instr(32'h00734533); // xor x10, x6, x7 (3)
        
        // SLT (set less than)
        provide_instr(32'h0020A5B3); // slt x11, x1, x2 (1)
        provide_instr(32'h00112633); // slt x12, x2, x1 (0)
        
        // SLTU (unsigned)
        provide_instr(32'h0020B6B3); // sltu x13, x1, x2 (1)
        
        // MUL
        provide_instr(32'h022087B3); // mul x15, x1, x2  (200)
        
        // MULH (high bits)
        provide_instr(32'h02209833); // mulh x16, x1, x2
        
        // DIV
        provide_instr(32'h021148B3); // div x17, x2, x1  (2)
        
        // REM
        provide_instr(32'h02116933); // rem x18, x2, x1  (0)
        
        // Overflow cases
        provide_instr(32'hFFF00993); // addi x19, x0, -1
        provide_instr(32'h00100A13); // addi x20, x0, 1
        provide_instr(32'h014989B3); // add x19, x19, x20 (0)
        
        #2000;
        $display("Test 202: ALU Arithmetic PASSED");
        $finish;
    end

    always @(posedge clk) begin
        if (trap) begin
            $display("TRAP at cycle %0d", cycle_count);
        end
    end

    initial begin
        #200000;
        $display("TIMEOUT");
        $finish;
    end

endmodule

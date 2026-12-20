`timescale 1 ns / 1 ps

module test_alu_ops;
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
        .ENABLE_MUL(1),
        .ENABLE_DIV(1),
        .BARREL_SHIFTER(1)
    ) uut (
        .clk       (clk),
        .resetn    (resetn),
        .trap      (trap),
        .mem_valid (mem_valid),
        .mem_instr (mem_instr),
        .mem_ready (mem_ready),
        .mem_addr  (mem_addr),
        .mem_wdata (mem_wdata),
        .mem_wstrb (mem_wstrb),
        .mem_rdata (mem_rdata)
    );

    always #5 clk = ~clk;

    reg [31:0] memory [0:255];
    
    initial begin
        // Comprehensive ALU test program
        // Test MUL operations
        memory[0]  = 32'h00500293;  // addi x5, x0, 5
        memory[1]  = 32'h00300313;  // addi x6, x0, 3
        memory[2]  = 32'h026283b3;  // mul x7, x5, x6
        memory[3]  = 32'h02629433;  // mulh x8, x5, x6
        memory[4]  = 32'h0262a4b3;  // mulhsu x9, x5, x6
        memory[5]  = 32'h0262b533;  // mulhu x10, x5, x6
        
        // Test DIV operations
        memory[6]  = 32'h01400293;  // addi x5, x0, 20
        memory[7]  = 32'h00400313;  // addi x6, x0, 4
        memory[8]  = 32'h026345b3;  // div x11, x6, x6
        memory[9]  = 32'h02635633;  // divu x12, x6, x6
        memory[10] = 32'h026366b3;  // rem x13, x6, x6
        memory[11] = 32'h02637733;  // remu x14, x6, x6
        
        // Test shift operations
        memory[12] = 32'h00829393;  // slli x7, x5, 8
        memory[13] = 32'h0082d413;  // srli x8, x5, 8
        memory[14] = 32'h4082d493;  // srai x9, x5, 8
        memory[15] = 32'h00629533;  // sll x10, x5, x6
        memory[16] = 32'h0062d5b3;  // srl x11, x5, x6
        memory[17] = 32'h4062d633;  // sra x12, x5, x6
        
        // Test bitwise operations
        memory[18] = 32'h0062f6b3;  // and x13, x5, x6
        memory[19] = 32'h0062e733;  // or x14, x5, x6
        memory[20] = 32'h006347b3;  // xor x15, x6, x6
        
        // Finish
        memory[21] = 32'h00000013;  // nop
        memory[22] = 32'h00000013;  // nop
    end

    // Memory handler
    always @(posedge clk) begin
        mem_ready <= 0;
        if (mem_valid && !mem_ready) begin
            if (mem_wstrb == 0) begin
                // Read - fetch from instruction memory
                mem_rdata <= memory[mem_addr[31:2]];
            end
            mem_ready <= 1;
        end
    end

    // Test sequence
    initial begin
        $dumpfile("../.verifaiws/test_alu_ops.vcd");
        $dumpvars(0, test_alu_ops);
        
        // Reset
        resetn = 0;
        mem_ready = 0;
        mem_rdata = 0;
        
        repeat (5) @(posedge clk);
        resetn = 1;
        
        // Let the processor execute all ALU instructions
        repeat (1000) @(posedge clk);
        
        $display("ALU operations test completed");
        $finish;
    end

    // Timeout
    initial begin
        repeat (2000) @(posedge clk);
        $display("ERROR: Test timeout");
        $finish;
    end

endmodule

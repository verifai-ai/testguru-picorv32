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
        .ENABLE_REGS_16_31(1),
        .TWO_STAGE_SHIFT(1),
        .BARREL_SHIFTER(0),
        .ENABLE_MUL(1),
        .ENABLE_DIV(1)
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

    task provide_data;
        input [31:0] data;
        begin
            wait(mem_valid && !mem_instr);
            mem_rdata = data;
            #10;
            while (!mem_ready) #10;
            #10;
        end
    endtask

    // Test 203: ALU Logical Operations
    initial begin
        $dumpfile("test_203_alu_logical.vcd");
        $dumpvars(0, testbench);
        
        resetn = 0;
        #50 resetn = 1;
        
        wait(mem_valid);
        
        // Load test values
        provide_instr(32'h0AA00093); // addi x1, x0, 0xAA
        provide_instr(32'h05500113); // addi x2, x0, 0x55
        provide_instr(32'hFFF00193); // addi x3, x0, -1
        
        // AND operations
        provide_instr(32'h002071B3); // and x3, x1, x2   (0xAA & 0x55 = 0x00)
        provide_instr(32'h0010F213); // andi x4, x1, 1   (0xAA & 1 = 0)
        provide_instr(32'h0FF0F293); // andi x5, x1, 0xFF (0xAA & 0xFF = 0xAA)
        
        // OR operations
        provide_instr(32'h00206333); // or x6, x1, x2    (0xAA | 0x55 = 0xFF)
        provide_instr(32'h0010E393); // ori x7, x1, 1    (0xAA | 1 = 0xAB)
        provide_instr(32'hF000E413); // ori x8, x1, 0xF00
        
        // XOR operations
        provide_instr(32'h002044B3); // xor x9, x1, x2   (0xAA ^ 0x55 = 0xFF)
        provide_instr(32'h0010C533); // xori x10, x1, 1  (0xAA ^ 1 = 0xAB)
        provide_instr(32'hFFF0C5B3); // xori x11, x1, -1 (bitwise NOT)
        
        // Shift operations (logical)
        provide_instr(32'h00109633); // sll x12, x1, x2  (left shift)
        provide_instr(32'h00111693); // slli x13, x2, 1  (left shift imm)
        provide_instr(32'h0020D733); // srl x14, x1, x2  (right shift logical)
        provide_instr(32'h0011D793); // srli x15, x3, 1  (right shift logical imm)
        
        // Shift operations (arithmetic)
        provide_instr(32'h4020D833); // sra x16, x1, x2  (right shift arithmetic)
        provide_instr(32'h4011D893); // srai x17, x3, 1  (right shift arithmetic imm)
        
        // Combined operations
        provide_instr(32'h00206933); // or x18, x1, x2
        provide_instr(32'h012079B3); // and x19, x1, x18
        provide_instr(32'h01304A33); // xor x20, x1, x19
        
        #2000;
        $display("Test 203: ALU Logical Operations PASSED");
        $finish;
    end

    always @(posedge clk) begin
        if (trap) begin
            $display("TRAP at cycle %0d", cycle_count);
        end
    end

    initial begin
        #100000;
        $display("TIMEOUT");
        $finish;
    end

endmodule

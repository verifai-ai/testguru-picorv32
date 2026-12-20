`timescale 1 ns / 1 ps

module test_206_shifts;
    reg clk = 1;
    reg resetn = 0;
    wire trap;

    always #5 clk = ~clk;

    wire mem_valid;
    wire mem_instr;
    reg mem_ready;
    wire [31:0] mem_addr;
    wire [31:0] mem_wdata;
    wire [3:0] mem_wstrb;
    reg [31:0] mem_rdata;

    wire [31:0] irq = 0;

    picorv32 #(
        .ENABLE_IRQ(0),
        .ENABLE_IRQ_QREGS(0),
        .ENABLE_IRQ_TIMER(0)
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
        .mem_rdata(mem_rdata),
        .irq(irq)
    );

    task provide_instr;
        input [31:0] instr;
        begin
            @(posedge clk);
            while (!mem_valid || !mem_instr) @(posedge clk);
            mem_rdata = instr;
            mem_ready = 1;
            @(posedge clk);
            mem_ready = 0;
        end
    endtask

    task provide_data;
        input [31:0] data;
        begin
            @(posedge clk);
            while (!mem_valid || mem_instr) @(posedge clk);
            mem_rdata = data;
            mem_ready = 1;
            @(posedge clk);
            mem_ready = 0;
        end
    endtask

    initial begin
        $dumpfile("test_206_shifts.vcd");
        $dumpvars(0, test_206_shifts);

        mem_ready = 0;
        mem_rdata = 0;

        repeat (5) @(posedge clk);
        resetn = 1;

        // Test SLL (Shift Left Logical) - rd = rs1 << rs2[4:0]
        provide_instr(32'h00000093); // ADDI x1, x0, 0
        provide_instr(32'h00800113); // ADDI x2, x0, 8
        provide_instr(32'h00500193); // ADDI x3, x0, 5
        provide_instr(32'h003112b3); // SLL x5, x2, x3  (8 << 5 = 256)

        // Test SRL (Shift Right Logical) - rd = rs1 >> rs2[4:0]
        provide_instr(32'h10000113); // ADDI x2, x0, 256
        provide_instr(32'h00400193); // ADDI x3, x0, 4
        provide_instr(32'h0031d333); // SRL x6, x3, x3  (4 >> 4 = 0)
        provide_instr(32'h00315333); // SRL x6, x2, x3  (256 >> 4 = 16)

        // Test SRA (Shift Right Arithmetic) - preserves sign bit
        provide_instr(32'hfff00113); // ADDI x2, x0, -1 (0xffffffff)
        provide_instr(32'h00400193); // ADDI x3, x0, 4
        provide_instr(32'h4031d3b3); // SRA x7, x3, x3  (4 >>> 4 = 0)
        provide_instr(32'h403153b3); // SRA x7, x2, x3  (-1 >>> 4 = -1)

        // Test SLLI (Shift Left Logical Immediate)
        provide_instr(32'h00100113); // ADDI x2, x0, 1
        provide_instr(32'h00511413); // SLLI x8, x2, 5  (1 << 5 = 32)

        // Test SRLI (Shift Right Logical Immediate)
        provide_instr(32'h08000113); // ADDI x2, x0, 128
        provide_instr(32'h00315493); // SRLI x9, x2, 3  (128 >> 3 = 16)

        // Test SRAI (Shift Right Arithmetic Immediate)
        provide_instr(32'hfff00113); // ADDI x2, x0, -1
        provide_instr(32'h40315513); // SRAI x10, x2, 3  (-1 >>> 3 = -1)

        repeat (10) @(posedge clk);
        $display("SHIFT tests completed");
        $finish;
    end
endmodule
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
    
    integer cycle_count = 0;
    
    picorv32 #(
        .ENABLE_MUL(1),
        .ENABLE_DIV(1),
        .ENABLE_FAST_MUL(0)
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
        mem_ready <= 0;
        if (resetn && mem_valid && !mem_ready) begin
            mem_ready <= 1;
            if (mem_instr) begin
                case (cycle_count)
                    0: mem_rdata <= 32'h00600093;  // addi x1, x0, 6
                    1: mem_rdata <= 32'h00300113;  // addi x2, x0, 3
                    2: mem_rdata <= 32'hffd00193;  // addi x3, x0, -3
                    // MUL operations
                    3: mem_rdata <= 32'h02208233;  // mul x4, x1, x2
                    4: mem_rdata <= 32'h022092b3;  // mulh x5, x1, x2
                    5: mem_rdata <= 32'h0220a333;  // mulhsu x6, x1, x2
                    6: mem_rdata <= 32'h0220b3b3;  // mulhu x7, x1, x2
                    7: mem_rdata <= 32'h02318433;  // mul x8, x3, x2
                    8: mem_rdata <= 32'h023194b3;  // mulh x9, x3, x2
                    // DIV operations
                    9: mem_rdata <= 32'h0220c533;  // div x10, x1, x2
                    10: mem_rdata <= 32'h0220d5b3; // divu x11, x1, x2
                    11: mem_rdata <= 32'h0220e633; // rem x12, x1, x2
                    12: mem_rdata <= 32'h0220f6b3; // remu x13, x1, x2
                    13: mem_rdata <= 32'h0231c733; // div x14, x3, x2
                    14: mem_rdata <= 32'h0231e7b3; // rem x15, x3, x2
                    // Division by zero
                    15: mem_rdata <= 32'h00000213; // addi x4, x0, 0
                    16: mem_rdata <= 32'h00409833; // sll x16, x1, x4
                    17: mem_rdata <= 32'h0240c8b3; // div x17, x1, x4
                    default: mem_rdata <= 32'h00000013; // nop
                endcase
            end else begin
                mem_rdata <= 32'h00000000;
            end
            cycle_count <= cycle_count + 1;
        end
    end
    
    initial begin
        $dumpfile(".verifaiws/test_83_alu_mul_div.vcd");
        $dumpvars(0, testbench);
        repeat (10) @(posedge clk);
        resetn <= 1;
        repeat (400) @(posedge clk);
        $finish;
    end
endmodule

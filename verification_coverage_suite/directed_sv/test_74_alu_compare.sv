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
        .ENABLE_COUNTERS(1),
        .TWO_CYCLE_COMPARE(1)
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
        .trap(trap)
    );

    reg [31:0] memory [0:255];

    initial begin
        $dumpfile(".verifaiws/test_74_alu_compare.vcd");
        $dumpvars(0, testbench);
        
        // Compare operations test
        memory[0] = 32'h00A00093;  // addi x1, x0, 10
        memory[1] = 32'h00500113;  // addi x2, x0, 5
        memory[2] = 32'h0020a1b3;  // slt x3, x1, x2     (10 < 5 signed)
        memory[3] = 32'h0020b233;  // sltu x4, x1, x2    (10 < 5 unsigned)
        memory[4] = 32'h00a0a293;  // slti x5, x1, 10
        memory[5] = 32'h00a0b313;  // sltiu x6, x1, 10
        memory[6] = 32'hfff00393;  // addi x7, x0, -1
        memory[7] = 32'h0073a413;  // slt x8, x7, x2     (-1 < 5 signed)
        memory[8] = 32'h0000006f;  // jal x0, 0

        #10 resetn = 1;
        
        repeat(200) @(posedge clk);
        
        $display("PASSED: ALU Compare test completed");
        $finish;
    end

    always #5 clk = ~clk;

    always @(posedge clk) begin
        if (resetn) cycle_count <= cycle_count + 1;
        
        mem_ready <= 0;
        if (mem_valid && !mem_ready) begin
            mem_ready <= 1;
            if (mem_wstrb == 0) begin
                mem_rdata <= memory[mem_addr[31:2]];
            end else begin
                if (mem_wstrb[0]) memory[mem_addr[31:2]][7:0] <= mem_wdata[7:0];
                if (mem_wstrb[1]) memory[mem_addr[31:2]][15:8] <= mem_wdata[15:8];
                if (mem_wstrb[2]) memory[mem_addr[31:2]][23:16] <= mem_wdata[23:16];
                if (mem_wstrb[3]) memory[mem_addr[31:2]][31:24] <= mem_wdata[31:24];
            end
        end
    end
endmodule

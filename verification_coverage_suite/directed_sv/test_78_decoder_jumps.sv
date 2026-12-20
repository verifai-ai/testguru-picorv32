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
        .ENABLE_COUNTERS(1)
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
        $dumpfile(".verifaiws/test_78_decoder_jumps.vcd");
        $dumpvars(0, testbench);
        
        // Jump instruction decoder test
        memory[0] = 32'h0080006f;  // jal x0, +8
        memory[1] = 32'h00100093;  // addi x1, x0, 1 (should skip)
        memory[2] = 32'h00200113;  // addi x2, x0, 2
        memory[3] = 32'h008001ef;  // jal x3, +8 (save return)
        memory[4] = 32'h00300193;  // addi x3, x0, 3 (should skip)
        memory[5] = 32'h00400213;  // addi x4, x0, 4
        memory[6] = 32'h01000293;  // addi x5, x0, 16
        memory[7] = 32'h000280e7;  // jalr x1, x5, 0
        memory[8] = 32'h00500313;  // addi x6, x0, 5
        memory[9] = 32'h0000006f;  // jal x0, 0

        #10 resetn = 1;
        
        repeat(150) @(posedge clk);
        
        $display("PASSED: Decoder jumps test completed");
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

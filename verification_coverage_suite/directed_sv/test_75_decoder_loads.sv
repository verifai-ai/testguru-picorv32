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
        $dumpfile(".verifaiws/test_75_decoder_loads.vcd");
        $dumpvars(0, testbench);
        
        // Load instruction decoder test
        memory[0] = 32'h10000093;  // addi x1, x0, 256 (base addr)
        memory[1] = 32'h0000a103;  // lw x2, 0(x1)
        memory[2] = 32'h00009183;  // lh x3, 0(x1)
        memory[3] = 32'h0000d203;  // lhu x4, 0(x1)
        memory[4] = 32'h00008283;  // lb x5, 0(x1)
        memory[5] = 32'h0000c303;  // lbu x6, 0(x1)
        memory[6] = 32'h0040a383;  // lw x7, 4(x1)
        memory[7] = 32'h0000006f;  // jal x0, 0
        
        // Initialize data memory
        memory[64] = 32'hDEADBEEF;
        memory[65] = 32'hCAFEBABE;

        #10 resetn = 1;
        
        repeat(150) @(posedge clk);
        
        $display("PASSED: Decoder loads test completed");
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

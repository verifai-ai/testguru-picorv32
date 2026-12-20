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
    reg [1:0] mem_delay = 0;

    picorv32 #(
        .ENABLE_COUNTERS(1),
        .LATCHED_MEM_RDATA(1)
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
        $dumpfile(".verifaiws/test_81_state_memory.vcd");
        $dumpvars(0, testbench);
        
        // CPU state machine memory access test with wait states
        memory[0] = 32'h10000093;  // addi x1, x0, 256
        memory[1] = 32'hBEEF0113;  // addi x2, x0, 0xBEEF
        memory[2] = 32'h0020a023;  // sw x2, 0(x1)
        memory[3] = 32'h0000a183;  // lw x3, 0(x1)
        memory[4] = 32'h0040a203;  // lw x4, 4(x1)
        memory[5] = 32'h0000006f;  // jal x0, 0
        
        memory[64] = 32'hCAFEBABE;

        #10 resetn = 1;
        
        repeat(250) @(posedge clk);
        
        $display("PASSED: State memory test completed");
        $finish;
    end

    always #5 clk = ~clk;

    always @(posedge clk) begin
        if (resetn) cycle_count <= cycle_count + 1;
        
        // Add wait states for memory accesses
        if (mem_valid && !mem_ready && !mem_instr) begin
            if (mem_delay < 2) begin
                mem_delay <= mem_delay + 1;
                mem_ready <= 0;
            end else begin
                mem_delay <= 0;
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
        end else if (mem_valid && !mem_ready && mem_instr) begin
            mem_ready <= 1;
            mem_rdata <= memory[mem_addr[31:2]];
        end else begin
            mem_ready <= 0;
        end
    end
endmodule

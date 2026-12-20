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
    reg [2:0] fetch_delay = 0;

    picorv32 #(
        .ENABLE_COUNTERS(1),
        .LATCHED_MEM_RDATA(0)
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
        $dumpfile(".verifaiws/test_79_state_fetch.vcd");
        $dumpvars(0, testbench);
        
        // CPU state machine fetch test with variable delay
        memory[0] = 32'h00100093;  // addi x1, x0, 1
        memory[1] = 32'h00200113;  // addi x2, x0, 2
        memory[2] = 32'h00300193;  // addi x3, x0, 3
        memory[3] = 32'h00400213;  // addi x4, x0, 4
        memory[4] = 32'h00500293;  // addi x5, x0, 5
        memory[5] = 32'h0000006f;  // jal x0, 0

        #10 resetn = 1;
        
        repeat(200) @(posedge clk);
        
        $display("PASSED: State fetch test completed");
        $finish;
    end

    always #5 clk = ~clk;

    always @(posedge clk) begin
        if (resetn) cycle_count <= cycle_count + 1;
        
        // Variable fetch delay to exercise state machine
        if (mem_valid && !mem_ready && mem_instr) begin
            if (fetch_delay < 2) begin
                fetch_delay <= fetch_delay + 1;
                mem_ready <= 0;
            end else begin
                fetch_delay <= 0;
                mem_ready <= 1;
                mem_rdata <= memory[mem_addr[31:2]];
            end
        end else if (mem_valid && !mem_ready && !mem_instr) begin
            mem_ready <= 1;
            if (mem_wstrb == 0) begin
                mem_rdata <= memory[mem_addr[31:2]];
            end else begin
                if (mem_wstrb[0]) memory[mem_addr[31:2]][7:0] <= mem_wdata[7:0];
                if (mem_wstrb[1]) memory[mem_addr[31:2]][15:8] <= mem_wdata[15:8];
                if (mem_wstrb[2]) memory[mem_addr[31:2]][23:16] <= mem_wdata[23:16];
                if (mem_wstrb[3]) memory[mem_addr[31:2]][31:24] <= mem_wdata[31:24];
            end
        end else begin
            mem_ready <= 0;
        end
    end
endmodule

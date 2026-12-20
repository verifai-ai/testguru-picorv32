// test_211_memory_interface.v - Memory interface edge cases
`timescale 1 ns / 1 ps

module testbench;
    reg clk = 1;
    reg resetn = 0;
    wire trap;
    wire mem_valid;
    wire mem_instr;
    reg mem_ready;
    wire [31:0] mem_addr;
    wire [31:0] mem_wdata;
    wire [3:0] mem_wstrb;
    reg [31:0] mem_rdata;

    always #5 clk = ~clk;

    picorv32 #(
        .ENABLE_COUNTERS(1),
        .COMPRESSED_ISA(1)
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

    reg [31:0] memory [0:255];
    integer i;

    initial begin
        for (i = 0; i < 256; i = i + 1)
            memory[i] = 32'h00000013; // nop

        // Store various instructions to test memory interface timing
        memory[0] = 32'h00500093;  // li x1, 5
        memory[1] = 32'h00a00113;  // li x2, 10
        memory[2] = 32'h002081b3;  // add x3, x1, x2
        memory[3] = 32'h00100073;  // ebreak
    end

    // Memory controller with variable latency
    reg [1:0] wait_count;
    always @(posedge clk) begin
        mem_ready <= 0;
        mem_rdata <= 32'h00000000;
        
        if (!resetn) begin
            wait_count <= 0;
        end else if (mem_valid && !mem_ready) begin
            if (wait_count == 2) begin
                mem_ready <= 1;
                if (|mem_wstrb) begin
                    // Write
                    if (mem_wstrb[0]) memory[mem_addr[9:2]][7:0] <= mem_wdata[7:0];
                    if (mem_wstrb[1]) memory[mem_addr[9:2]][15:8] <= mem_wdata[15:8];
                    if (mem_wstrb[2]) memory[mem_addr[9:2]][23:16] <= mem_wdata[23:16];
                    if (mem_wstrb[3]) memory[mem_addr[9:2]][31:24] <= mem_wdata[31:24];
                end else begin
                    // Read
                    mem_rdata <= memory[mem_addr[9:2]];
                end
                wait_count <= 0;
            end else begin
                wait_count <= wait_count + 1;
            end
        end
    end

    initial begin
        $dumpfile(".verifaiws/test_211.vcd");
        $dumpvars(0, testbench);

        repeat (10) @(posedge clk);
        resetn <= 1;

        repeat (1000) @(posedge clk);

        if (trap) begin
            $display("Memory interface test completed - PASSED");
        end else begin
            $display("No trap - TEST FAILED");
        end
        $finish;
    end

    initial begin
        #100000;
        $display("TIMEOUT - TEST FAILED");
        $finish;
    end
endmodule

// test_212_csr_trap.v - CSR operations and trap handling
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
        .ENABLE_COUNTERS64(1),
        .ENABLE_IRQ(1),
        .ENABLE_IRQ_TIMER(1)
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
            memory[i] = 32'h00000013;

        // CSR instructions
        memory[0] = 32'hc0002573;  // rdcycle x10
        memory[1] = 32'hc8002573;  // rdcycleh x10
        memory[2] = 32'hc0102573;  // rdtime x10
        memory[3] = 32'hc8102573;  // rdtimeh x10
        memory[4] = 32'hc0202573;  // rdinstret x10
        memory[5] = 32'hc8202573;  // rdinstreth x10
        memory[6] = 32'h00100073;  // ebreak (trap)
    end

    always @(posedge clk) begin
        mem_ready <= 0;
        mem_rdata <= 32'h00000000;
        
        if (resetn && mem_valid && !mem_ready) begin
            mem_ready <= 1;
            if (|mem_wstrb) begin
                if (mem_wstrb[0]) memory[mem_addr[9:2]][7:0] <= mem_wdata[7:0];
                if (mem_wstrb[1]) memory[mem_addr[9:2]][15:8] <= mem_wdata[15:8];
                if (mem_wstrb[2]) memory[mem_addr[9:2]][23:16] <= mem_wdata[23:16];
                if (mem_wstrb[3]) memory[mem_addr[9:2]][31:24] <= mem_wdata[31:24];
            end else begin
                mem_rdata <= memory[mem_addr[9:2]];
            end
        end
    end

    initial begin
        $dumpfile("test_212.vcd");
        $dumpvars(0, testbench);

        repeat (10) @(posedge clk);
        resetn <= 1;

        repeat (500) @(posedge clk);

        if (trap) begin
            $display("CSR/trap test completed - PASSED");
        end else begin
            $display("No trap detected - TEST FAILED");
        end
        $finish;
    end

    initial begin
        #50000;
        $display("TIMEOUT - TEST FAILED");
        $finish;
    end
endmodule

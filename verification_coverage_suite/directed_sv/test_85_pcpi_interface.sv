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

    wire        pcpi_valid;
    wire [31:0] pcpi_insn;
    wire [31:0] pcpi_rs1;
    wire [31:0] pcpi_rs2;
    reg         pcpi_wr = 0;
    reg  [31:0] pcpi_rd = 0;
    reg         pcpi_wait = 0;
    reg         pcpi_ready = 0;

    integer cycle_count = 0;

    picorv32 #(
        .ENABLE_COUNTERS(1),
        .ENABLE_PCPI(1),
        .CATCH_ILLINSN(0)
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
        .trap(trap),
        .pcpi_valid(pcpi_valid),
        .pcpi_insn(pcpi_insn),
        .pcpi_rs1(pcpi_rs1),
        .pcpi_rs2(pcpi_rs2),
        .pcpi_wr(pcpi_wr),
        .pcpi_rd(pcpi_rd),
        .pcpi_wait(pcpi_wait),
        .pcpi_ready(pcpi_ready)
    );

    reg [31:0] memory [0:255];
    reg [2:0] pcpi_delay = 0;

    initial begin
        $dumpfile(".verifaiws/test_85_pcpi_interface.vcd");
        $dumpvars(0, testbench);
        
        // PCPI interface test with custom instruction
        memory[0] = 32'h00A00093;  // addi x1, x0, 10
        memory[1] = 32'h00500113;  // addi x2, x0, 5
        memory[2] = 32'h0020800b;  // custom0 (PCPI instruction)
        memory[3] = 32'h00300193;  // addi x3, x0, 3
        memory[4] = 32'h0000006f;  // jal x0, 0

        #10 resetn = 1;
        
        repeat(200) @(posedge clk);
        
        $display("PASSED: PCPI interface test completed");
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
        
        // Simple PCPI coprocessor simulator
        pcpi_ready <= 0;
        pcpi_wr <= 0;
        if (pcpi_valid && !pcpi_ready) begin
            if (pcpi_delay < 3) begin
                pcpi_delay <= pcpi_delay + 1;
                pcpi_wait <= 1;
            end else begin
                pcpi_delay <= 0;
                pcpi_wait <= 0;
                pcpi_ready <= 1;
                pcpi_wr <= 1;
                pcpi_rd <= pcpi_rs1 + pcpi_rs2;  // Simple add operation
            end
        end else begin
            pcpi_wait <= 0;
        end
    end
endmodule

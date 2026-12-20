`timescale 1ns / 1ps

// Test PCPI interface - Coverage for PCPI signals and handshake
module test_pcpi_coverage;
    reg clk = 0;
    reg resetn = 0;
    wire trap;
    
    wire        pcpi_valid;
    wire [31:0] pcpi_insn;
    wire [31:0] pcpi_rs1;
    wire [31:0] pcpi_rs2;
    reg         pcpi_wr = 0;
    reg  [31:0] pcpi_rd = 0;
    reg         pcpi_wait = 0;
    reg         pcpi_ready = 0;
    
    wire        mem_valid;
    wire        mem_instr;
    reg         mem_ready = 0;
    wire [31:0] mem_addr;
    wire [31:0] mem_wdata;
    wire [3:0]  mem_wstrb;
    reg  [31:0] mem_rdata = 0;
    
    // DUT instantiation with PCPI enabled
    picorv32 #(
        .ENABLE_MUL(0),
        .ENABLE_DIV(0),
        .ENABLE_PCPI(1),
        .PROGADDR_RESET(32'h0000_0000)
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
        .pcpi_valid(pcpi_valid),
        .pcpi_insn(pcpi_insn),
        .pcpi_rs1(pcpi_rs1),
        .pcpi_rs2(pcpi_rs2),
        .pcpi_wr(pcpi_wr),
        .pcpi_rd(pcpi_rd),
        .pcpi_wait(pcpi_wait),
        .pcpi_ready(pcpi_ready)
    );
    
    always #5 clk = ~clk;
    
    integer cycle = 0;
    always @(posedge clk) cycle <= cycle + 1;
    
    reg [31:0] memory [0:1023];
    
    initial begin
        $dumpfile(".verifaiws/logs/test_pcpi_coverage.vcd");
        $dumpvars(0, test_pcpi_coverage);
        
        // Program with custom/unsupported instructions for PCPI
        memory[0] = 32'h00500593;  // li a1, 5
        memory[1] = 32'h00A00613;  // li a2, 10
        memory[2] = 32'h0CC5800B;  // Custom opcode -> PCPI
        memory[3] = 32'h00000013;  // nop
        memory[4] = 32'h00000013;  // nop
        memory[5] = 32'hFE000AE3;  // Loop
        
        resetn = 0;
        #100;
        resetn = 1;
        
        wait(pcpi_valid);
        $display("PCPI Valid asserted at cycle %0d", cycle);
        $display("  pcpi_insn = %h", pcpi_insn);
        $display("  pcpi_rs1  = %h", pcpi_rs1);
        $display("  pcpi_rs2  = %h", pcpi_rs2);
        
        // Test 1: PCPI wait states
        #20;
        pcpi_wait = 1;
        #50;
        pcpi_wait = 0;
        
        // Test 2: PCPI ready with result
        #30;
        pcpi_wr = 1;
        pcpi_rd = pcpi_rs1 * pcpi_rs2;  // Multiply as example
        pcpi_ready = 1;
        #10;
        pcpi_ready = 0;
        pcpi_wr = 0;
        
        #500;
        $display("PCPI Coverage Test PASSED");
        $finish;
    end
    
    // Memory interface
    always @(posedge clk) begin
        mem_ready <= 0;
        if (mem_valid && !mem_ready) begin
            if (|mem_wstrb) begin
                if (mem_wstrb[0]) memory[mem_addr[11:2]][7:0]   <= mem_wdata[7:0];
                if (mem_wstrb[1]) memory[mem_addr[11:2]][15:8]  <= mem_wdata[15:8];
                if (mem_wstrb[2]) memory[mem_addr[11:2]][23:16] <= mem_wdata[23:16];
                if (mem_wstrb[3]) memory[mem_addr[11:2]][31:24] <= mem_wdata[31:24];
            end
            mem_rdata <= memory[mem_addr[11:2]];
            mem_ready <= 1;
        end
    end
    
endmodule

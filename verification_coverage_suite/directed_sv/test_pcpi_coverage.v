`timescale 1ns/1ps

module test_pcpi_coverage;
    reg clk = 0;
    reg resetn = 0;
    wire trap;
    
    wire mem_valid;
    wire mem_instr;
    reg mem_ready = 0;
    wire [31:0] mem_addr;
    wire [31:0] mem_wdata;
    wire [3:0] mem_wstrb;
    reg [31:0] mem_rdata = 0;
    
    // PCPI interface
    wire pcpi_valid;
    wire [31:0] pcpi_insn;
    wire [31:0] pcpi_rs1;
    wire [31:0] pcpi_rs2;
    reg pcpi_wr = 0;
    reg [31:0] pcpi_rd = 0;
    reg pcpi_wait = 0;
    reg pcpi_ready = 0;
    
    reg [31:0] memory [0:2047];
    
    picorv32 #(
        .ENABLE_PCPI(1),
        .ENABLE_MUL(0),
        .ENABLE_DIV(0)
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
    
    initial begin
        $readmemh("test_pcpi_coverage.hex", memory);
    end
    
    always #5 clk = ~clk;
    
    reg [31:0] cycle_count = 0;
    always @(posedge clk) begin
        if (resetn) cycle_count <= cycle_count + 1;
    end
    
    // Memory interface
    always @(posedge clk) begin
        mem_ready <= 0;
        if (resetn && mem_valid && !mem_ready) begin
            if (mem_addr < 32'h2000) begin
                if (|mem_wstrb) begin
                    if (mem_wstrb[0]) memory[mem_addr[12:2]][7:0] <= mem_wdata[7:0];
                    if (mem_wstrb[1]) memory[mem_addr[12:2]][15:8] <= mem_wdata[15:8];
                    if (mem_wstrb[2]) memory[mem_addr[12:2]][23:16] <= mem_wdata[23:16];
                    if (mem_wstrb[3]) memory[mem_addr[12:2]][31:24] <= mem_wdata[31:24];
                end
                mem_rdata <= memory[mem_addr[12:2]];
                mem_ready <= 1;
            end
        end
    end
    
    // PCPI co-processor simulation - test various response patterns
    reg [3:0] pcpi_test_state = 0;
    reg [7:0] wait_counter = 0;
    
    always @(posedge clk) begin
        pcpi_ready <= 0;
        pcpi_wait <= 0;
        pcpi_wr <= 0;
        
        if (!resetn) begin
            pcpi_test_state <= 0;
            wait_counter <= 0;
        end else if (pcpi_valid) begin
            case (pcpi_test_state)
                0: begin  // Immediate ready response
                    pcpi_ready <= 1;
                    pcpi_wr <= 1;
                    pcpi_rd <= pcpi_rs1 + pcpi_rs2;
                    pcpi_test_state <= 1;
                end
                1: begin  // Wait response, then ready
                    if (wait_counter < 3) begin
                        pcpi_wait <= 1;
                        wait_counter <= wait_counter + 1;
                    end else begin
                        pcpi_ready <= 1;
                        pcpi_wr <= 1;
                        pcpi_rd <= pcpi_rs1 ^ pcpi_rs2;
                        wait_counter <= 0;
                        pcpi_test_state <= 2;
                    end
                end
                2: begin  // Longer wait, then ready
                    if (wait_counter < 10) begin
                        pcpi_wait <= 1;
                        wait_counter <= wait_counter + 1;
                    end else begin
                        pcpi_ready <= 1;
                        pcpi_wr <= 1;
                        pcpi_rd <= pcpi_rs1 | pcpi_rs2;
                        wait_counter <= 0;
                        pcpi_test_state <= 3;
                    end
                end
                3: begin  // Timeout test - never respond
                    // Let it timeout
                    if (wait_counter < 200) begin
                        wait_counter <= wait_counter + 1;
                    end else begin
                        wait_counter <= 0;
                        pcpi_test_state <= 0;
                    end
                end
                default: pcpi_test_state <= 0;
            endcase
        end
    end
    
    initial begin
        $dumpfile(".verifaiws/test_pcpi_coverage.vcd");
        $dumpvars(0, test_pcpi_coverage);
        #10 resetn = 1;
        #20000;
        $display("PCPI Coverage Test PASS");
        $finish;
    end
    
    always @(posedge clk) begin
        if (resetn && trap) begin
            $display("PCPI Coverage Test FAIL: Unexpected trap at cycle %0d", cycle_count);
            $finish;
        end
    end
endmodule

`timescale 1 ns / 1 ps

module test_pcpi;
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

    picorv32 uut (
        .clk        (clk),
        .resetn     (resetn),
        .trap       (trap),
        .mem_valid  (mem_valid),
        .mem_instr  (mem_instr),
        .mem_ready  (mem_ready),
        .mem_addr   (mem_addr),
        .mem_wdata  (mem_wdata),
        .mem_wstrb  (mem_wstrb),
        .mem_rdata  (mem_rdata),
        .pcpi_valid (pcpi_valid),
        .pcpi_insn  (pcpi_insn),
        .pcpi_rs1   (pcpi_rs1),
        .pcpi_rs2   (pcpi_rs2),
        .pcpi_wr    (pcpi_wr),
        .pcpi_rd    (pcpi_rd),
        .pcpi_wait  (pcpi_wait),
        .pcpi_ready (pcpi_ready)
    );

    always #5 clk = ~clk;

    reg [31:0] memory [0:255];
    
    initial begin
        // Load values and use custom instructions
        memory[0] = 32'h00500093;  // addi x1, x0, 5
        memory[1] = 32'h00300113;  // addi x2, x0, 3
        memory[2] = 32'h0020b00b;  // custom0 (triggers PCPI)
        memory[3] = 32'h00000013;  // nop
        memory[4] = 32'h0020c08b;  // custom1 (triggers PCPI)
        memory[5] = 32'h00000013;  // nop
        memory[6] = 32'h00000000;  // end
    end

    // Simple PCPI coprocessor mock
    reg [2:0] pcpi_state = 0;
    always @(posedge clk) begin
        if (!resetn) begin
            pcpi_ready <= 0;
            pcpi_wr <= 0;
            pcpi_wait <= 0;
            pcpi_state <= 0;
        end else begin
            pcpi_ready <= 0;
            pcpi_wr <= 0;
            
            if (pcpi_valid && !pcpi_wait && !pcpi_ready) begin
                pcpi_wait <= 1;
                pcpi_state <= 0;
            end
            
            if (pcpi_wait) begin
                pcpi_state <= pcpi_state + 1;
                if (pcpi_state == 3) begin
                    pcpi_wait <= 0;
                    pcpi_ready <= 1;
                    pcpi_wr <= 1;
                    pcpi_rd <= pcpi_rs1 + pcpi_rs2; // Simple addition
                end
            end
        end
    end

    always @(posedge clk) begin
        mem_ready <= 0;
        if (mem_valid && !mem_ready) begin
            if (|mem_wstrb) begin
                if (mem_wstrb[0]) memory[mem_addr[31:2]][7:0]   <= mem_wdata[7:0];
                if (mem_wstrb[1]) memory[mem_addr[31:2]][15:8]  <= mem_wdata[15:8];
                if (mem_wstrb[2]) memory[mem_addr[31:2]][23:16] <= mem_wdata[23:16];
                if (mem_wstrb[3]) memory[mem_addr[31:2]][31:24] <= mem_wdata[31:24];
            end else begin
                mem_rdata <= memory[mem_addr[31:2]];
            end
            mem_ready <= 1;
        end
    end

    initial begin
        $dumpfile("../.verifaiws/test_pcpi.vcd");
        $dumpvars(0, test_pcpi);
        
        @(posedge clk);
        resetn = 1;
        
        repeat(150) @(posedge clk);
        
        $display("PCPI test completed");
        $finish;
    end

    initial begin
        repeat(200) @(posedge clk);
        $display("TIMEOUT");
        $finish;
    end
endmodule

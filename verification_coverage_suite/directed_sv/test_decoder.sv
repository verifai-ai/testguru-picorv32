`timescale 1 ns / 1 ps

module test_decoder;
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

    picorv32 #(
        .ENABLE_COUNTERS(1),
        .ENABLE_COUNTERS64(1),
        .ENABLE_REGS_16_31(1),
        .ENABLE_REGS_DUALPORT(1)
    ) uut (
        .clk       (clk),
        .resetn    (resetn),
        .trap      (trap),
        .mem_valid (mem_valid),
        .mem_instr (mem_instr),
        .mem_ready (mem_ready),
        .mem_addr  (mem_addr),
        .mem_wdata (mem_wdata),
        .mem_wstrb (mem_wstrb),
        .mem_rdata (mem_rdata)
    );

    always #5 clk = ~clk;

    reg [31:0] memory [0:255];
    
    initial begin
        // Diverse instruction types to exercise decoder
        memory[0]  = 32'h00100093;  // addi x1, x0, 1
        memory[1]  = 32'h00200113;  // addi x2, x0, 2
        memory[2]  = 32'h002081b3;  // add x3, x1, x2
        memory[3]  = 32'h40208233;  // sub x4, x1, x2
        memory[4]  = 32'h002092b3;  // sll x5, x1, x2
        memory[5]  = 32'h0020a333;  // slt x6, x1, x2
        memory[6]  = 32'h0020b3b3;  // sltu x7, x1, x2
        memory[7]  = 32'h0020c433;  // xor x8, x1, x2
        memory[8]  = 32'h0020d4b3;  // srl x9, x1, x2
        memory[9]  = 32'h4020d533;  // sra x10, x1, x2
        memory[10] = 32'h0020e5b3;  // or x11, x1, x2
        memory[11] = 32'h0020f633;  // and x12, x1, x2
        memory[12] = 32'h00209693;  // slli x13, x1, 2
        memory[13] = 32'h0020d713;  // srli x14, x1, 2
        memory[14] = 32'h4020d793;  // srai x15, x1, 2
        memory[15] = 32'h00a00813;  // addi x16, x0, 10
        memory[16] = 32'h01000893;  // addi x17, x0, 16
        memory[17] = 32'hfff88893;  // addi x17, x17, -1
        memory[18] = 32'hfe0916e3;  // bne x17, x0, -20 (loop)
        memory[19] = 32'h00000013;  // nop
        memory[20] = 32'h00000000;  // end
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
        $dumpfile("../.verifaiws/test_decoder.vcd");
        $dumpvars(0, test_decoder);
        
        @(posedge clk);
        resetn = 1;
        
        repeat(200) @(posedge clk);
        
        $display("Decoder test completed");
        $finish;
    end

    initial begin
        repeat(300) @(posedge clk);
        $display("TIMEOUT");
        $finish;
    end
endmodule

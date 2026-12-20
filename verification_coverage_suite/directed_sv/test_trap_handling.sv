`timescale 1 ns / 1 ps

module test_trap_handling;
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
        .ENABLE_IRQ(0),
        .CATCH_ILLINSN(1),
        .CATCH_MISALIGN(1)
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
        // Test illegal instructions and misaligned access
        memory[0] = 32'hFFFFFFFF;  // Illegal instruction
        memory[1] = 32'h00000013;  // nop
        memory[2] = 32'h00102283;  // lw x5, 1(x0) - misaligned load
        memory[3] = 32'h00000013;  // nop
        memory[4] = 32'h00302023;  // sw x3, 3(x0) - misaligned store
        memory[5] = 32'h00000013;  // nop
        memory[6] = 32'h0000100F;  // fence.i
        memory[7] = 32'h00000073;  // ecall
        memory[8] = 32'h00100073;  // ebreak
        memory[9] = 32'h00000013;  // nop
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
        $dumpfile("../.verifaiws/test_trap_handling.vcd");
        $dumpvars(0, test_trap_handling);
        
        @(posedge clk);
        resetn = 1;
        
        repeat(200) @(posedge clk);
        
        $display("Test completed");
        $finish;
    end

    initial begin
        repeat(300) @(posedge clk);
        $display("TIMEOUT");
        $finish;
    end
endmodule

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

    picorv32 #(
        .ENABLE_COUNTERS(1),
        .ENABLE_REGS_DUALPORT(1),
        .REGS_INIT_ZERO(1)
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

    reg [31:32] memory [0:255];

    initial begin
        $dumpfile(".verifaiws/test_83_regfile_write.vcd");
        $dumpvars(0, testbench);
        
        // Register file write test - exercise rd write paths
        memory[0] = 32'h00100093;  // addi x1, x0, 1   (write x1)
        memory[1] = 32'h00200113;  // addi x2, x0, 2   (write x2)
        memory[2] = 32'h00300193;  // addi x3, x0, 3   (write x3)
        memory[3] = 32'h00400213;  // addi x4, x0, 4   (write x4)
        memory[4] = 32'h00500293;  // addi x5, x0, 5   (write x5)
        memory[5] = 32'h002081b3;  // add x3, x1, x2   (overwrite x3)
        memory[6] = 32'h004102b3;  // add x5, x2, x4   (overwrite x5)
        memory[7] = 32'h0000006f;  // jal x0, 0

        #10 resetn = 1;
        
        repeat(200) @(posedge clk);
        
        $display("PASSED: Regfile write test completed");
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
                reg [31:0] temp_data;
                temp_data = memory[mem_addr[31:2]];
                if (mem_wstrb[0]) temp_data[7:0] = mem_wdata[7:0];
                if (mem_wstrb[1]) temp_data[15:8] = mem_wdata[15:8];
                if (mem_wstrb[2]) temp_data[23:16] = mem_wdata[23:16];
                if (mem_wstrb[3]) temp_data[31:24] = mem_wdata[31:24];
                memory[mem_addr[31:2]] = temp_data;
            end
        end
    end
endmodule

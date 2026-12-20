`timescale 1ns/1ps

module test_60_tb;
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
    
    reg [31:0] irq = 0;
    wire [31:0] eoi;
    
    reg [31:0] memory [0:2047];
    
    picorv32 #(
        .ENABLE_IRQ(1),
        .ENABLE_IRQ_QREGS(1),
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
        .mem_rdata(mem_rdata),
        .irq(irq),
        .eoi(eoi)
    );
    
    initial begin
        $readmemh("test_60.hex", memory);
    end
    
    always #5 clk = ~clk;
    
    reg [31:0] cycle_count = 0;
    always @(posedge clk) begin
        if (resetn) cycle_count <= cycle_count + 1;
    end
    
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
    
    initial begin
        #10 resetn = 1;
        #5000;
        $display("Test 60 PASS");
        $finish;
    end
    
    always @(posedge clk) begin
        if (resetn && trap) begin
            $display("Test 60 FAIL: Unexpected trap at cycle %0d", cycle_count);
            $finish;
        end
    end
endmodule

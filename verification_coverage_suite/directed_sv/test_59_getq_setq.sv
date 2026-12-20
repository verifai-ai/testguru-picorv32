// Test 59: getq/setq with all Q registers (q0-q3)
`timescale 1 ns / 1 ps

module testbench;
    reg clk = 1;
    always #5 clk = ~clk;

    reg resetn = 0;
    wire trap;
    reg mem_ready = 1;
    wire mem_valid;
    wire [31:0] mem_addr;
    wire [31:0] mem_wdata;
    wire [3:0] mem_wstrb;
    reg [31:0] mem_rdata = 0;
    reg [31:0] irq = 0;
    wire [31:0] eoi;

    picorv32 #(
        .ENABLE_IRQ(1),
        .ENABLE_IRQ_QREGS(1),
        .PROGADDR_IRQ(32'h0000_0100)
    ) uut (
        .clk(clk), .resetn(resetn), .trap(trap),
        .mem_valid(mem_valid), .mem_addr(mem_addr), .mem_wdata(mem_wdata),
        .mem_wstrb(mem_wstrb), .mem_rdata(mem_rdata), .mem_ready(mem_ready),
        .irq(irq), .eoi(eoi)
    );

    initial begin
        $dumpfile("test_59.vcd");
        $dumpvars(0, testbench);
        repeat (10) @(posedge clk);
        resetn <= 1;
        repeat (5) @(posedge clk);

        // Load values into x1-x3
        @(posedge clk);
        if (mem_valid && !mem_wstrb && mem_addr == 0) mem_rdata <= 32'h0dead0b7; // lui x1, 0xdead
        @(posedge clk);
        if (mem_valid && !mem_wstrb && mem_addr == 4) mem_rdata <= 32'h0beef137; // lui x2, 0xbeef
        @(posedge clk);
        if (mem_valid && !mem_wstrb && mem_addr == 8) mem_rdata <= 32'h012341b7; // lui x3, 0x1234

        // setq q0, x1; setq q1, x2; setq q2, x3
        @(posedge clk);
        if (mem_valid && !mem_wstrb && mem_addr == 12) mem_rdata <= 32'h0600_108b; // setq q0, x1
        @(posedge clk);
        if (mem_valid && !mem_wstrb && mem_addr == 16) mem_rdata <= 32'h0608_110b; // setq q1, x2
        @(posedge clk);
        if (mem_valid && !mem_wstrb && mem_addr == 20) mem_rdata <= 32'h0610_118b; // setq q2, x3

        // getq x4, q0; getq x5, q1; getq x6, q2
        @(posedge clk);
        if (mem_valid && !mem_wstrb && mem_addr == 24) mem_rdata <= 32'h0640_020b; // getq x4, q0
        @(posedge clk);
        if (mem_valid && !mem_wstrb && mem_addr == 28) mem_rdata <= 32'h0648_028b; // getq x5, q1
        @(posedge clk);
        if (mem_valid && !mem_wstrb && mem_addr == 32) mem_rdata <= 32'h0650_030b; // getq x6, q2

        repeat (15) @(posedge clk);
        $display("getq/setq all Q registers test completed");
        $finish;
    end
endmodule

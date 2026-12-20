// Test 55: IRQ state transitions (irq_state 00 -> 01 -> 10)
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
    integer state_cnt = 0;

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
        $dumpfile("test_55.vcd");
        $dumpvars(0, testbench);
        repeat (10) @(posedge clk);
        resetn <= 1;
        repeat (5) @(posedge clk);

        // Unmask all IRQs then wait
        @(posedge clk);
        if (mem_valid && !mem_wstrb && mem_addr == 0) mem_rdata <= 32'h0600_000b; // maskirq x0, x0, x0
        @(posedge clk);
        if (mem_valid && !mem_wstrb && mem_addr == 4) mem_rdata <= 32'h0620_000b; // waitirq x0
        repeat (3) @(posedge clk);

        // Exercise state transitions: 00 (idle) -> 01 (pending) -> 10 (in handler)
        irq <= 32'h0000_0004; // Assert IRQ 2
        repeat (8) @(posedge clk);
        
        // Provide IRQ handler code
        if (mem_valid && !mem_wstrb && mem_addr == 32'h0000_0100) mem_rdata <= 32'h0640_000b; // getq q1, q0
        @(posedge clk);
        if (mem_valid && !mem_wstrb && mem_addr == 32'h0000_0104) mem_rdata <= 32'h0680_000b; // retirq
        
        repeat (15) @(posedge clk);
        
        // De-assert IRQ
        irq <= 0;
        
        repeat (10) @(posedge clk);
        $display("IRQ state transitions test completed");
        $finish;
    end
endmodule

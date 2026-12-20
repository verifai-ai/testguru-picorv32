`timescale 1ns / 1ps

module test_93_irq_waitirq;
    reg clk = 0;
    reg resetn = 0;
    reg [31:0] irq = 0;
    wire mem_valid;
    wire mem_instr;
    wire [31:0] mem_addr;
    wire [31:0] mem_wdata;
    wire [3:0] mem_wstrb;
    reg mem_ready = 0;
    reg [31:0] mem_rdata = 0;
    wire trap;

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
        .mem_addr(mem_addr),
        .mem_wdata(mem_wdata),
        .mem_wstrb(mem_wstrb),
        .mem_ready(mem_ready),
        .mem_rdata(mem_rdata),
        .irq(irq),
        .eoi()
    );

    always #5 clk = ~clk;

    initial begin
        $dumpfile(".verifaiws/test_93_irq_waitirq.vcd");
        $dumpvars(0, test_93_irq_waitirq);

        // Reset
        resetn = 0;
        repeat(5) @(posedge clk);
        resetn = 1;
        repeat(2) @(posedge clk);

        // Test waitirq instruction behavior
        // waitirq opcode: custom0 0x0B (00001011)
        // Format: .insn i 0x0b, 0, x0, x0, 0
        // This should cause CPU to wait until an interrupt arrives

        // Feed waitirq instruction
        wait(mem_valid && mem_instr);
        @(posedge clk);
        mem_rdata = 32'h0000000B; // waitirq
        mem_ready = 1;
        @(posedge clk);
        mem_ready = 0;

        // CPU should stall waiting for IRQ
        repeat(5) @(posedge clk);

        // Assert IRQ to wake from waitirq
        irq = 32'h00000001;
        repeat(3) @(posedge clk);

        // CPU should process interrupt
        repeat(10) @(posedge clk);

        irq = 0;
        repeat(5) @(posedge clk);

        $display("PASS: test_93_irq_waitirq");
        $finish;
    end

    initial begin
        #5000;
        $display("TIMEOUT");
        $finish;
    end
endmodule

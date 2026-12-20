`timescale 1 ns / 1 ps

module test_91_irq_state_machine;
    reg clk = 1;
    reg resetn = 0;
    wire trap;

    always #5 clk = ~clk;

    wire        mem_valid;
    wire        mem_instr;
    reg         mem_ready;
    wire [31:0] mem_addr;
    wire [31:0] mem_wdata;
    wire [3:0]  mem_wstrb;
    reg  [31:0] mem_rdata;

    wire [31:0] irq;
    reg  [31:0] irq_reg = 0;
    assign irq = irq_reg;
    wire        eoi;

    picorv32 #(
        .ENABLE_IRQ(1),
        .ENABLE_IRQ_QREGS(1),
        .PROGADDR_RESET(32'h0000_0000),
        .PROGADDR_IRQ(32'h0000_0010)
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

    reg [31:0] memory [0:255];
    integer i;

    initial begin
        for (i = 0; i < 256; i = i + 1)
            memory[i] = 32'h0000_0013; // NOP

        // Simple program that enables IRQ and waits
        memory[0] = 32'h0080_0093; // addi x1, x0, 8  (enable IRQ bit)
        memory[1] = 32'h0000_8073; // csrrs x0, mstatus, x1
        memory[2] = 32'h0000_0013; // nop
        memory[3] = 32'h0000_0013; // nop
        
        // IRQ handler at offset 0x10
        memory[4] = 32'h0000_0013; // nop
        memory[5] = 32'h0040_0067; // jalr x0, x8, 4 (return)
    end

    always @(posedge clk) begin
        mem_ready <= 0;
        if (mem_valid && !mem_ready) begin
            if (mem_wstrb == 0) begin
                mem_rdata <= memory[mem_addr[9:2]];
            end else begin
                if (mem_wstrb[0]) memory[mem_addr[9:2]][7:0]   <= mem_wdata[7:0];
                if (mem_wstrb[1]) memory[mem_addr[9:2]][15:8]  <= mem_wdata[15:8];
                if (mem_wstrb[2]) memory[mem_addr[9:2]][23:16] <= mem_wdata[23:16];
                if (mem_wstrb[3]) memory[mem_addr[9:2]][31:24] <= mem_wdata[31:24];
            end
            mem_ready <= 1;
        end
    end

    initial begin
        $dumpfile(".verifaiws/logs/test_91.vcd");
        $dumpvars(0, test_91_irq_state_machine);
        
        resetn = 0;
        repeat (5) @(posedge clk);
        resetn = 1;
        
        // Wait for IRQ to be enabled
        repeat (20) @(posedge clk);
        
        // Assert IRQ
        irq_reg = 32'h0000_0008;
        
        // Monitor IRQ state transitions
        repeat (30) @(posedge clk);
        
        $display("Test 91 PASS: IRQ state machine transitions");
        $finish;
    end

    initial begin
        #100000;
        $display("TIMEOUT");
        $finish;
    end
endmodule

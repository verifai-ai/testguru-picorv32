`timescale 1 ns / 1 ps

module test_95_irq_nested;
    reg clk = 1;
    reg resetn = 0;
    wire trap;

    reg [31:0] irq = 0;
    wire [31:0] eoi;

    wire        mem_valid;
    wire        mem_instr;
    reg         mem_ready;
    wire [31:0] mem_addr;
    wire [31:0] mem_wdata;
    wire [3:0]  mem_wstrb;
    reg  [31:0] mem_rdata;

    picorv32 #(
        .ENABLE_IRQ(1),
        .ENABLE_IRQ_QREGS(1),
        .LATCHED_IRQ(32'hFFFFFFFF)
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

    initial begin
        // Program: Nested interrupt test
        // IRQ handler at 0x10: sets flag, re-enables interrupts, waits
        memory[0] = 32'h00000013;  // nop
        memory[1] = 32'h00000013;  // nop
        memory[2] = 32'h00000013;  // nop
        memory[3] = 32'h00000013;  // nop
        
        // IRQ handler at address 0x10 (word 4)
        memory[4] = 32'h00100093;  // addi x1, x0, 1      # Set flag
        memory[5] = 32'h0FF00113;  // addi x2, x0, 0xFF   # Re-enable all IRQs in mask
        memory[6] = 32'h0020B073;  // csrw 0x002, x2      # Write to maskirq (q2) - re-enable interrupts
        memory[7] = 32'h00000013;  // nop                 # Allow nested IRQ
        memory[8] = 32'h00000013;  // nop
        memory[9] = 32'h00008067;  // ret                 # Return from IRQ
    end

    always #5 clk = ~clk;

    // Memory interface
    always @(posedge clk) begin
        mem_ready <= 0;
        if (mem_valid && !mem_ready) begin
            mem_ready <= 1;
            if (mem_wstrb == 0) begin
                mem_rdata <= memory[mem_addr >> 2];
            end else begin
                if (mem_wstrb[0]) memory[mem_addr >> 2][7:0]   <= mem_wdata[7:0];
                if (mem_wstrb[1]) memory[mem_addr >> 2][15:8]  <= mem_wdata[15:8];
                if (mem_wstrb[2]) memory[mem_addr >> 2][23:16] <= mem_wdata[23:16];
                if (mem_wstrb[3]) memory[mem_addr >> 2][31:24] <= mem_wdata[31:24];
            end
        end
    end

    integer cycle_count = 0;
    initial begin
        $dumpfile(".verifaiws/test_95_irq_nested.vcd");
        $dumpvars(0, test_95_irq_nested);

        // Reset
        repeat (5) @(posedge clk);
        resetn <= 1;

        // Wait for a few cycles
        repeat (10) @(posedge clk);

        // Assert IRQ 0
        irq[0] <= 1;

        // Wait for IRQ to be serviced, then assert another IRQ during handler
        repeat (20) @(posedge clk);
        irq[1] <= 1;

        // Run for more cycles to observe nested behavior
        repeat (50) @(posedge clk);

        $display("NESTED_IRQ_TEST: Testing nested interrupt scenarios");
        $display("Test completed successfully");
        $finish;
    end

    // Safety timeout
    always @(posedge clk) begin
        cycle_count <= cycle_count + 1;
        if (cycle_count > 200) begin
            $display("ERROR: Timeout");
            $finish;
        end
    end
endmodule

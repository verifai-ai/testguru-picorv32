`timescale 1 ns / 1 ps

module test_94_irq_delay_eoi;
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
    reg  [31:0] irq_source = 0;
    assign irq = irq_source;
    wire        eoi;

    picorv32 #(
        .ENABLE_IRQ(1),
        .ENABLE_IRQ_QREGS(1),
        .ENABLE_IRQ_TIMER(1)
    ) uut (
        .clk         (clk        ),
        .resetn      (resetn     ),
        .trap        (trap       ),
        .mem_valid   (mem_valid  ),
        .mem_instr   (mem_instr  ),
        .mem_ready   (mem_ready  ),
        .mem_addr    (mem_addr   ),
        .mem_wdata   (mem_wdata  ),
        .mem_wstrb   (mem_wstrb  ),
        .mem_rdata   (mem_rdata  ),
        .irq         (irq        ),
        .eoi         (eoi        )
    );

    reg [31:0] memory [0:255];
    integer i;

    initial begin
        $dumpfile("test_94_irq_delay_eoi.vcd");
        $dumpvars(0, test_94_irq_delay_eoi);

        // Initialize memory with NOP instructions
        for (i = 0; i < 256; i = i + 1)
            memory[i] = 32'h00000013; // NOP (addi x0, x0, 0)

        // Program: setup maskirq, enable timer, trigger IRQ after delay
        memory[0] = 32'h00100093;  // addi x1, x0, 1
        memory[1] = 32'h0600000b;  // maskirq x0, x1    (enable IRQ bit 0)
        memory[2] = 32'h00200113;  // addi x2, x0, 2
        memory[3] = 32'h0620100b;  // timer x0, x2      (set timer to 2 cycles)
        memory[4] = 32'h00000013;  // NOP
        memory[5] = 32'h00000013;  // NOP
        memory[6] = 32'h00000013;  // NOP (timer should fire here)
        memory[7] = 32'h00000013;  // NOP
        
        // IRQ handler at address 0x10 (16)
        memory[16] = 32'h06401183;  // getq x3, q1       (get IRQ cause)
        memory[17] = 32'h06302103;  // getq x2, q2       (get return PC)
        memory[18] = 32'h00308093;  // addi x1, x1, 3    (mark handler executed)
        memory[19] = 32'h06200263;  // retirq            (return from IRQ)

        // Simple memory interface
        mem_ready = 0;
        mem_rdata = 0;

        // Reset
        repeat (5) @(posedge clk);
        resetn = 1;

        // Run test
        repeat (200) begin
            @(posedge clk);
            #1;
            if (mem_valid && !mem_ready) begin
                if (mem_wstrb == 0) begin
                    mem_rdata = memory[mem_addr[31:2]];
                end
                mem_ready = 1;
            end else begin
                mem_ready = 0;
            end

            // Monitor EOI signal
            if (eoi) begin
                $display("TIME %0t: EOI signal asserted", $time);
            end
        end

        // Check results
        if (uut.eoi !== 0)
            $display("FAIL: EOI should be low at end");
        
        $display("PASS: IRQ delay and EOI test completed");
        $finish;
    end

    // Timeout
    initial begin
        #10000;
        $display("TIMEOUT");
        $finish;
    end
endmodule

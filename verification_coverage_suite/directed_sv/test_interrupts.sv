`timescale 1 ns / 1 ps

module test_interrupts;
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

    // Instantiate with IRQ enabled
    picorv32 #(
        .ENABLE_IRQ(1),
        .ENABLE_IRQ_QREGS(1),
        .ENABLE_IRQ_TIMER(1),
        .LATCHED_IRQ(32'hffffffff),
        .PROGADDR_RESET(32'h0000_0000),
        .PROGADDR_IRQ(32'h0000_0010)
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
        .mem_rdata (mem_rdata),
        .irq       (irq),
        .eoi       (eoi)
    );

    always #5 clk = ~clk;

    reg [31:0] memory [0:255];
    
    initial begin
        // Load test program
        // Address 0x00: Set up mie (enable interrupts)
        memory[0] = 32'h00100293;  // addi x5, x0, 1      
        memory[1] = 32'h30429073;  // csrw mie, x5
        
        // Address 0x08: Enable global interrupts  
        memory[2] = 32'h00100313;  // addi x6, x0, 1
        memory[3] = 32'h30031073;  // csrw mstatus, x6
        
        // Address 0x10: Wait for interrupt (IRQ handler at 0x10)
        memory[4] = 32'h10500073;  // wfi / waitirq
        memory[5] = 32'h00000013;  // nop
        
        // Address 0x18: Service routine - mask IRQ
        memory[6] = 32'h00100393;  // addi x7, x0, 1
        memory[7] = 32'h30739073;  // csrw 0x307, x7 (maskirq)
        
        // Address 0x20: Return from interrupt
        memory[8] = 32'h10200073;  // retirq
        memory[9] = 32'h00000013;  // nop
        
        // Address 0x28: Test timer
        memory[10] = 32'h20000293; // addi x5, x0, 0x200
        memory[11] = 32'h30529073; // csrw 0x305, x5 (timer)
        memory[12] = 32'h00000013; // nop
        memory[13] = 32'h00000013; // nop
        
        // Finish
        memory[14] = 32'h00000000;
    end

    // Memory interface
    always @(posedge clk) begin
        mem_ready <= 0;
        if (mem_valid && !mem_ready) begin
            if (|mem_wstrb) begin
                // Write
                if (mem_wstrb[0]) memory[mem_addr[31:2]][7:0]   <= mem_wdata[7:0];
                if (mem_wstrb[1]) memory[mem_addr[31:2]][15:8]  <= mem_wdata[15:8];
                if (mem_wstrb[2]) memory[mem_addr[31:2]][23:16] <= mem_wdata[23:16];
                if (mem_wstrb[3]) memory[mem_addr[31:2]][31:24] <= mem_wdata[31:24];
            end else begin
                // Read
                mem_rdata <= memory[mem_addr[31:2]];
            end
            mem_ready <= 1;
        end
    end

    // Test sequence
    integer cycle;
    initial begin
        $dumpfile("../.verifaiws/test_interrupts.vcd");
        $dumpvars(0, test_interrupts);
        
        cycle = 0;
        @(posedge clk);
        resetn = 1;
        
        // Wait for setup instructions
        repeat(20) @(posedge clk);
        
        // Trigger interrupt on IRQ line 0
        irq[0] = 1;
        $display("T=%0t Asserting IRQ[0]", $time);
        
        // Wait for interrupt to be acknowledged
        repeat(30) @(posedge clk);
        
        // Clear interrupt
        irq[0] = 0;
        
        // Wait for return from interrupt
        repeat(20) @(posedge clk);
        
        // Trigger multiple interrupts
        irq[2] = 1;
        irq[5] = 1;
        $display("T=%0t Asserting IRQ[2] and IRQ[5]", $time);
        
        repeat(30) @(posedge clk);
        irq[2] = 0;
        irq[5] = 0;
        
        repeat(20) @(posedge clk);
        
        $display("Test completed");
        $finish;
    end

    // Timeout
    initial begin
        repeat(500) @(posedge clk);
        $display("TIMEOUT");
        $finish;
    end
endmodule

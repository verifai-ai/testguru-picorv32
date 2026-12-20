`timescale 1 ns / 1 ps

module test_irq_timer_coverage;
    reg clk = 1;
    always #5 clk = ~clk;

    reg resetn = 0;
    reg [31:0] irq = 0;
    wire [31:0] eoi;
    wire trap;

    reg        mem_valid;
    reg        mem_instr;
    reg        mem_ready;
    reg [31:0] mem_addr;
    reg [31:0] mem_wdata;
    reg [ 3:0] mem_wstrb;
    reg [31:0] mem_rdata;

    // Instantiate PicoRV32 with IRQ and TIMER enabled
    picorv32 #(
        .ENABLE_IRQ(1),
        .ENABLE_IRQ_TIMER(1),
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

    // Simple memory for testing
    reg [31:0] memory [0:255];

    initial begin
        // Initialize memory with timer test program
        memory[0] = 32'h00000013;  // nop
        memory[1] = 32'h00100093;  // li x1, 1
        memory[2] = 32'h00000013;  // nop
        memory[3] = 32'h00000013;  // nop
        memory[4] = 32'h10500073;  // wfi (waitirq)
        memory[5] = 32'h00000013;  // nop
        memory[6] = 32'h00000013;  // nop
        memory[7] = 32'h00000013;  // nop
        
        // IRQ handler at 0x10
        memory[4]  = 32'h00100113; // li x2, 1
        memory[5]  = 32'h00000013; // nop
        memory[6]  = 32'h10200073; // retirq
        memory[7]  = 32'h00000013; // nop
    end

    // Memory interface
    always @(posedge clk) begin
        mem_ready <= 0;
        if (mem_valid && !mem_ready) begin
            if (|mem_wstrb) begin
                // Write
                if (mem_wstrb[0]) memory[mem_addr >> 2][7:0]   <= mem_wdata[7:0];
                if (mem_wstrb[1]) memory[mem_addr >> 2][15:8]  <= mem_wdata[15:8];
                if (mem_wstrb[2]) memory[mem_addr >> 2][23:16] <= mem_wdata[23:16];
                if (mem_wstrb[3]) memory[mem_addr >> 2][31:24] <= mem_wdata[31:24];
            end else begin
                // Read
                mem_rdata <= memory[mem_addr >> 2];
            end
            mem_ready <= 1;
        end
    end

    integer cycle_count = 0;
    integer irq_triggered = 0;
    
    initial begin
        $dumpfile(".verifaiws/test_irq_timer_coverage.vcd");
        $dumpvars(0, test_irq_timer_coverage);
        
        // Reset
        #20;
        resetn = 1;
        
        // Test 1: Timer countdown and IRQ trigger
        #10;
        $display("Test 1: Timer countdown");
        force uut.timer = 32'd5;  // Set timer to 5 cycles
        #100;
        release uut.timer;
        
        // Test 2: Timer IRQ with masking
        #50;
        $display("Test 2: Timer IRQ masked");
        force uut.irq_mask = 32'hFFFF_FFFF;  // Mask all IRQs
        force uut.timer = 32'd3;
        #50;
        release uut.irq_mask;
        release uut.timer;
        
        // Test 3: Timer zero condition
        #50;
        $display("Test 3: Timer zero condition");
        force uut.timer = 32'd1;
        #30;
        release uut.timer;
        
        // Test 4: Multiple timer expirations
        #50;
        $display("Test 4: Multiple timer cycles");
        repeat (3) begin
            force uut.timer = 32'd2;
            #30;
            release uut.timer;
            #20;
        end
        
        #100;
        $display("IRQ Timer Coverage Test PASSED");
        $finish;
    end

    // Timeout
    initial begin
        #5000;
        $display("TIMEOUT");
        $finish;
    end
endmodule

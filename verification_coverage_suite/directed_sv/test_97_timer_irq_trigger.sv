`timescale 1ns / 1ps

// Test 97: Timer IRQ Trigger
// Verifies timer countdown from N to 0 triggers IRQ on pending[0]
module test_97_timer_irq_trigger;
    reg clk = 0;
    reg resetn = 0;
    reg [31:0] irq = 0;
    wire trap;
    wire [31:0] mem_addr;
    wire mem_valid;
    wire mem_ready;
    wire [31:0] mem_wdata;
    wire [3:0] mem_wstrb;
    reg [31:0] mem_rdata = 0;
    wire [31:0] eoi;
    
    picorv32 #(
        .ENABLE_IRQ(1),
        .ENABLE_IRQ_TIMER(1),
        .LATCHED_IRQ(32'hffffffff),
        .PROGADDR_RESET(32'h0000_0000),
        .PROGADDR_IRQ(32'h0000_0040)
    ) uut (
        .clk(clk),
        .resetn(resetn),
        .trap(trap),
        .mem_valid(mem_valid),
        .mem_addr(mem_addr),
        .mem_wdata(mem_wdata),
        .mem_wstrb(mem_wstrb),
        .mem_rdata(mem_rdata),
        .mem_ready(mem_ready),
        .irq(irq),
        .eoi(eoi)
    );
    
    // Simple memory model
    reg [31:0] memory [0:255];
    assign mem_ready = mem_valid;
    
    always @(posedge clk) begin
        if (mem_valid && !mem_wstrb) begin
            mem_rdata <= memory[mem_addr[9:2]];
        end
        if (mem_valid && mem_wstrb) begin
            if (mem_wstrb[0]) memory[mem_addr[9:2]][7:0] <= mem_wdata[7:0];
            if (mem_wstrb[1]) memory[mem_addr[9:2]][15:8] <= mem_wdata[15:8];
            if (mem_wstrb[2]) memory[mem_addr[9:2]][23:16] <= mem_wdata[23:16];
            if (mem_wstrb[3]) memory[mem_addr[9:2]][31:24] <= mem_wdata[31:24];
        end
    end
    
    always #5 clk = ~clk;
    
    integer i;
    initial begin
        $dumpfile(".verifaiws/test_97.vcd");
        $dumpvars(0, test_97_timer_irq_trigger);
        
        // Initialize memory with small program
        for (i = 0; i < 256; i = i + 1) memory[i] = 32'h00000013; // nop
        
        // Program: Set timer to 10, wait for IRQ
        memory[0] = 32'h00a00513; // li a0, 10
        memory[1] = 32'h0280050b; // timer x0, a0  (0x05<<25 | 10<<15 | 0x0b)
        memory[2] = 32'h00000513; // li a0, 0
        memory[3] = 32'h0180050b; // maskirq x0, a0  (0x03<<25 | 10<<15 | 0x0b)
        memory[4] = 32'h00000013; // nop (wait loop)
        memory[5] = 32'h00000013; // nop
        memory[6] = 32'hffdff06f; // j -4 (loop forever)
        
        // IRQ handler at offset 16 (0x40)
        memory[16] = 32'h00100593; // li a1, 1  (flag IRQ received)
        memory[17] = 32'h00200513; // li a0, 2
        memory[18] = 32'h00a51073; // csrw retirq, a0  (RETIRQ with return PC)
        
        resetn = 0;
        #20;
        resetn = 1;
        
        // Monitor instruction execution and internal state
        repeat (200) @(posedge clk) begin
            if (mem_valid && !mem_wstrb)
                $display("t=%0t: Fetch addr=%h, data=%h, timer=%0d, instr_timer=%b, cpu_state=%0d", 
                    $time, mem_addr, memory[mem_addr[9:2]], uut.timer, uut.instr_timer, uut.cpu_state);
        end
        
        // Check timer triggered IRQ (pending[0] should be set or eoi should pulse)
        if (uut.irq_pending[0] === 1'b1 || eoi === 1'b1) begin
            $display("PASS: Timer IRQ triggered (pending[0]=%b, eoi=%b)", uut.irq_pending[0], eoi);
        end else begin
            $display("FAIL: Timer IRQ not pending after countdown");
            $display("  timer=%0d, pending=%b, eoi=%b", uut.timer, uut.irq_pending, eoi);
        end
        $finish;
    end
    
    // Timeout
    initial begin
        #10000;
        $display("TIMEOUT");
        $finish;
    end
endmodule

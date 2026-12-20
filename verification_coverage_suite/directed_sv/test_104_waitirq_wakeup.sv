`timescale 1ns / 1ps

module test_104_waitirq_wakeup;
    reg clk = 0;
    reg resetn = 0;
    wire trap;
    
    reg [31:0] irq = 0;
    
    wire        mem_valid;
    wire        mem_instr;
    wire        mem_ready;
    wire [31:0] mem_addr;
    wire [31:0] mem_wdata;
    wire [3:0]  mem_wstrb;
    reg  [31:0] mem_rdata;
    
    wire [31:0] eoi;
    
    // Instantiate PicoRV32 with IRQ
    picorv32 #(
        .ENABLE_IRQ(1),
        .ENABLE_IRQ_QREGS(0),
        .ENABLE_IRQ_TIMER(0),
        .PROGADDR_IRQ(32'h0000_0100)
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
    
    // Clock generation
    always #5 clk = ~clk;
    
    // Simple instruction memory
    reg [31:0] imem [0:127];
    
    initial begin
        // Main program at 0x00
        imem[0] = 32'h0000_0013; // nop
        imem[1] = 32'h0030_056B; // waitirq (custom-2, funct3=011)
        imem[2] = 32'h0000_0013; // nop (should only execute after wakeup)
        imem[3] = 32'h0000_006F; // jal x0, 0 (loop)
        
        // IRQ handler at 0x100
        imem[64] = 32'h0000_0013; // nop
        imem[65] = 32'h0020_056B; // retirq
    end
    
    // Memory interface
    reg mem_ready_next;
    always @(posedge clk) begin
        mem_ready_next <= mem_valid && !mem_ready;
    end
    assign mem_ready = mem_ready_next;
    
    always @* begin
        if (mem_valid && mem_addr < 512)
            mem_rdata = imem[mem_addr >> 2];
        else
            mem_rdata = 32'h0000_0013; // NOP
    end
    
    // Monitor for WAITIRQ blocking and wakeup
    reg waitirq_seen = 0;
    reg wakeup_seen = 0;
    reg [31:0] last_pc = 0;
    
    always @(posedge clk) begin
        if (mem_valid && mem_instr) begin
            if (mem_addr == 4) begin // WAITIRQ instruction
                waitirq_seen <= 1;
                $display("WAITIRQ executed at time %0t", $time);
            end
            if (waitirq_seen && mem_addr == 8) begin // Instruction after WAITIRQ
                wakeup_seen <= 1;
                $display("CPU resumed after WAITIRQ at time %0t", $time);
            end
        end
    end
    
    // Test sequence
    initial begin
        $dumpfile("test_104.vcd");
        $dumpvars(0, test_104_waitirq_wakeup);
        
        // Reset
        #20 resetn = 1;
        
        // Wait for WAITIRQ to block
        #300;
        
        // Assert IRQ to wake up
        irq[0] = 1;
        $display("IRQ[0] asserted to wake CPU at time %0t", $time);
        
        // Wait for wakeup
        #500;
        
        // Deassert IRQ
        irq[0] = 0;
        
        #200;
        
        if (waitirq_seen && wakeup_seen) begin
            $display("PASS: test_104_waitirq_wakeup - CPU blocked and woke up");
        end else if (waitirq_seen) begin
            $display("FAIL: test_104_waitirq_wakeup - CPU blocked but did not wake");
        end else begin
            $display("FAIL: test_104_waitirq_wakeup - WAITIRQ not executed");
        end
        $finish;
    end
    
    // Timeout
    initial begin
        #2000;
        $display("TIMEOUT");
        $finish;
    end
endmodule

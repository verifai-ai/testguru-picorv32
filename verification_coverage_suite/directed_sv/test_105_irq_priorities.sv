`timescale 1ns / 1ps

module test_105_irq_priorities;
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
        .ENABLE_IRQ_QREGS(1),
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
        imem[1] = 32'h0000_0013; // nop
        imem[2] = 32'h0000_0013; // nop
        imem[3] = 32'h0000_006F; // jal x0, 0 (loop)
        
        // IRQ handler at 0x100
        // Use GETQ to read which IRQ triggered (stored in q1)
        imem[64] = 32'h0001_052B; // getq x10, q1 (read IRQ ID)
        imem[65] = 32'h0000_0013; // nop
        imem[66] = 32'h0020_056B; // retirq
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
    
    // Track which IRQs triggered
    reg [7:0] irq_order [0:7];
    integer irq_count = 0;
    
    always @(posedge clk) begin
        if (eoi != 0 && irq_count < 8) begin
            // EOI indicates which IRQ was serviced
            irq_order[irq_count] = eoi[7:0];
            irq_count = irq_count + 1;
            $display("IRQ serviced: 0x%02h (count=%0d) at time %0t", eoi[7:0], irq_count, $time);
        end
    end
    
    // Test sequence
    initial begin
        $dumpfile("test_105.vcd");
        $dumpvars(0, test_105_irq_priorities);
        
        // Reset
        #20 resetn = 1;
        
        // Wait a bit
        #100;
        
        // Assert multiple IRQs simultaneously: IRQ[0], IRQ[3], IRQ[7]
        irq = 32'h0000_0089; // bits 0, 3, 7
        $display("Multiple IRQs asserted: 0x%08h at time %0t", irq, $time);
        
        // Wait for IRQs to be serviced
        #1500;
        
        // Deassert IRQs
        irq = 0;
        
        #200;
        
        // Check priority: lowest bit (IRQ[0]) should be serviced first
        if (irq_count >= 1) begin
            if (irq_order[0][0]) begin // IRQ[0] should be first
                $display("PASS: test_105_irq_priorities - IRQ[0] serviced first (priority correct)");
            end else begin
                $display("FAIL: test_105_irq_priorities - IRQ[0] NOT serviced first");
            end
        end else begin
            $display("FAIL: test_105_irq_priorities - No IRQs serviced");
        end
        $finish;
    end
    
    // Timeout
    initial begin
        #3000;
        $display("TIMEOUT");
        $finish;
    end
endmodule

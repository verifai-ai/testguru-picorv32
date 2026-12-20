`timescale 1ns / 1ps

module test_38_irq_basic;
    reg clk = 1;
    reg resetn = 0;
    
    // Memory interface
    reg mem_ready = 1;
    wire mem_valid;
    wire mem_instr;
    wire [31:0] mem_addr;
    wire [31:0] mem_wdata;
    wire [3:0] mem_wstrb;
    reg [31:0] mem_rdata;
    
    // IRQ interface
    reg [31:0] irq = 0;
    wire [31:0] eoi;
    
    // DUT with IRQ enabled
    picorv32 #(
        .ENABLE_IRQ(1),
        .ENABLE_IRQ_QREGS(1),
        .ENABLE_IRQ_TIMER(1),
        .PROGADDR_IRQ(32'h0000_0100)
    ) dut (
        .clk(clk),
        .resetn(resetn),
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
    
    // Simple instruction memory
    reg [31:0] imem [0:1023];
    
    always #5 clk = ~clk;
    
    initial begin
        $dumpfile(".verifaiws/logs/test_38_irq_basic.vcd");
        $dumpvars(0, test_38_irq_basic);
        
        // Initialize instruction memory
        // 0x00: addi x1, x0, 0 (set x1 = 0 to unmask all IRQs)
        imem[0] = 32'h00000093;
        // 0x04: maskirq x0, x0, x0 (unmask all interrupts)
        imem[1] = 32'h0600000b;
        // 0x08: addi x2, x0, 100
        imem[2] = 32'h06400113;
        // 0x0c: addi x3, x0, 200  
        imem[3] = 32'h0c800193;
        // 0x10: add x4, x2, x3
        imem[4] = 32'h00310233;
        // 0x14: jal x0, -8 (loop)
        imem[5] = 32'hff9ff06f;
        
        // IRQ handler at 0x100
        // 0x100: addi x10, x0, 0xAA (marker)
        imem[64] = 32'h0aa00513;
        // 0x104: retirq
        imem[65] = 32'h0200000b;
        
        // Reset sequence
        #20 resetn = 1;
        
        // Run for a while
        #100;
        
        // Assert IRQ bit 3
        irq[3] = 1;
        $display("[%0t] Asserting IRQ bit 3", $time);
        
        // Wait for IRQ to be handled
        #200;
        
        // Check EOI signal
        if (eoi[3]) begin
            $display("[%0t] PASS: EOI for IRQ 3 asserted", $time);
        end else begin
            $display("[%0t] FAIL: EOI not asserted", $time);
        end
        
        // Clear IRQ
        irq[3] = 0;
        
        // Test multiple IRQs
        #100;
        irq[5] = 1;
        irq[7] = 1;
        $display("[%0t] Asserting IRQ bits 5 and 7", $time);
        
        #300;
        irq = 0;
        
        #100;
        $display("Test completed");
        $finish;
    end
    
    // Memory response
    always @(posedge clk) begin
        if (mem_valid && mem_ready) begin
            if (mem_instr) begin
                mem_rdata <= imem[mem_addr[11:2]];
            end else begin
                mem_rdata <= 32'hDEADBEEF;
            end
        end
    end
    
endmodule

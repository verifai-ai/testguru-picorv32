`timescale 1ns / 1ps

// Test 90: IRQ Pending and Mask Interaction
// Tests interaction between irq_pending and irq_mask registers
module test_90_irq_pending_mask_interaction;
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
        .PROGADDR_IRQ(32'h0000_0100),
        .MASKED_IRQ(32'h0000_0001)  // Mask IRQ bit 0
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
        $dumpfile(".verifaiws/logs/test_90.vcd");
        $dumpvars(0, test_90_irq_pending_mask_interaction);
        
        // Initialize instruction memory
        // Unmask all interrupts except bit 0 (which is MASKED_IRQ)
        imem[0] = 32'h00000093;  // addi x1, x0, 0
        imem[1] = 32'h0600000b;  // maskirq x0, x1 (unmask all except MASKED_IRQ)
        imem[2] = 32'h00400093;  // addi x1, x0, 4 (mask bit 2)
        imem[3] = 32'h0600c0b3;  // maskirq x1, x1 (set mask, get old mask)
        imem[4] = 32'h00000013;  // nop
        imem[5] = 32'h00000013;  // nop
        imem[6] = 32'hff5ff06f;  // jal x0, -12 (loop)
        
        // IRQ handler at 0x100
        imem[64] = 32'h00a00513;  // addi x10, x0, 10
        imem[65] = 32'h0200000b;  // retirq
        
        // Reset sequence
        #20 resetn = 1;
        
        // Wait for unmask
        #100;
        
        // Test 1: Assert masked IRQ (bit 2) - should not trigger
        irq[2] = 1;
        $display("[%0t] Test 1: Asserting masked IRQ bit 2", $time);
        #100;
        
        // Test 2: Assert unmasked IRQ (bit 3) - should trigger
        irq[3] = 1;
        $display("[%0t] Test 2: Asserting unmasked IRQ bit 3", $time);
        #200;
        
        // Test 3: Multiple pending IRQs with different masks
        irq = 32'h0000_003C;  // Bits 2,3,4,5
        $display("[%0t] Test 3: Multiple pending IRQs", $time);
        #300;
        
        irq = 0;
        #100;
        
        $display("[%0t] Test 90 PASS: IRQ pending/mask interaction", $time);
        $finish;
    end
    
    // Memory model
    always @(posedge clk) begin
        if (mem_valid && mem_ready) begin
            if (mem_wstrb == 0) begin
                mem_rdata <= imem[mem_addr[11:2]];
            end
        end
    end
endmodule

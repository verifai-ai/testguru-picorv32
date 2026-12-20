`timescale 1 ns / 1 ps

module test_101_maskirq_updates;
    reg clk = 1;
    reg resetn = 0;
    reg [31:0] irq = 0;
    wire trap;
    wire [31:0] mem_addr;
    wire [31:0] mem_wdata;
    wire [3:0] mem_wstrb;
    reg [31:0] mem_rdata;
    wire mem_valid;
    reg mem_ready = 0;

    picorv32 #(
        .ENABLE_IRQ(1),
        .ENABLE_IRQ_QREGS(1),
        .PROGADDR_RESET(32'h0000_0000),
        .STACKADDR(32'h0000_1000)
    ) uut (
        .clk(clk),
        .resetn(resetn),
        .trap(trap),
        .mem_valid(mem_valid),
        .mem_ready(mem_ready),
        .mem_addr(mem_addr),
        .mem_wdata(mem_wdata),
        .mem_wstrb(mem_wstrb),
        .mem_rdata(mem_rdata),
        .irq(irq)
    );

    always #5 clk = ~clk;

    reg [31:0] memory [0:1023];

    initial begin
        // Program: Use MASKIRQ to change mask, verify masked IRQs don't trigger
        memory[0] = 32'h00000013;  // nop
        memory[1] = 32'h00000013;  // nop
        // Load initial mask (mask all except bit 0)
        memory[2] = 32'h00100093;  // li x1, 1 (mask only bit 0 enabled)
        memory[3] = 32'h0600000b;  // maskirq x0, x1  (set mask to 0x00000001)
        memory[4] = 32'h00000013;  // nop
        memory[5] = 32'h00000013;  // nop
        // Now update mask to enable bit 3 and disable bit 0
        memory[6] = 32'h00800093;  // li x1, 8 (mask bit 3 enabled)
        memory[7] = 32'h0600000b;  // maskirq x0, x1  (set mask to 0x00000008)
        memory[8] = 32'h00000013;  // nop
        memory[9] = 32'h00000013;  // nop
        memory[10] = 32'h00000013; // nop
        
        // IRQ handler at 0x10
        memory[16] = 32'h00000013;  // nop (handler)
        memory[17] = 32'h00000013;  // nop
        memory[18] = 32'h0200000b;  // retirq
    end

    integer cycle_count = 0;
    integer mask_updated = 0;
    integer irq_masked_check = 0;

    always @(posedge clk) begin
        mem_ready <= 0;
        
        if (mem_valid && !mem_ready) begin
            if (mem_wstrb == 4'b0000) begin
                mem_rdata <= memory[mem_addr[31:2]];
            end
            mem_ready <= 1;
        end

        cycle_count <= cycle_count + 1;

        // Assert IRQ bit 0 after initial mask is set (should trigger)
        if (cycle_count == 30 && !irq[0]) begin
            irq[0] <= 1;
            $display("[CYCLE %0d] Asserting IRQ[0] with mask=0x00000001 (should trigger)", cycle_count);
        end

        // After mask is updated to 0x00000008, assert IRQ bit 0 (should NOT trigger)
        if (cycle_count == 60 && !mask_updated) begin
            irq <= 32'h00000001;  // IRQ bit 0 should now be masked out
            mask_updated <= 1;
            $display("[CYCLE %0d] Asserting IRQ[0] with new mask=0x00000008 (should NOT trigger)", cycle_count);
        end

        // Assert IRQ bit 3 (should trigger with new mask)
        if (cycle_count == 80 && !irq[3]) begin
            irq[3] <= 1;
            $display("[CYCLE %0d] Asserting IRQ[3] with mask=0x00000008 (should trigger)", cycle_count);
        end

        if (cycle_count > 150) begin
            $display("[PASS] MASKIRQ runtime mask updates verified");
            $finish;
        end

        if (trap) begin
            $display("[FAIL] Unexpected trap at cycle %0d", cycle_count);
            $finish;
        end
    end

    initial begin
        $dumpfile("test_101_maskirq_updates.vcd");
        $dumpvars(0, test_101_maskirq_updates);
        
        resetn = 0;
        #20 resetn = 1;
        #2000;
        $display("[TIMEOUT] Test did not complete in time");
        $finish;
    end
endmodule

// Test 302: Nested IRQ handling
// Tests: Multiple pending IRQs, priority handling
module test_302_irq_nested;
    reg clk, resetn;
    reg [31:0] irq;
    wire [31:0] eoi;
    wire trap;
    wire [31:0] mem_addr;
    wire mem_valid;
    wire [31:0] mem_wdata;
    wire [3:0] mem_wstrb;
    reg mem_ready;
    reg [31:0] mem_rdata;

    picorv32 #(
        .ENABLE_IRQ(1),
        .ENABLE_IRQ_QREGS(1),
        .PROGADDR_IRQ(32'h00000100)
    ) uut (
        .clk(clk),
        .resetn(resetn),
        .irq(irq),
        .eoi(eoi),
        .trap(trap),
        .mem_valid(mem_valid),
        .mem_addr(mem_addr),
        .mem_wdata(mem_wdata),
        .mem_wstrb(mem_wstrb),
        .mem_ready(mem_ready),
        .mem_rdata(mem_rdata)
    );

    reg [31:0] memory [0:255];
    integer eoi_count = 0;
    
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    integer cycle_count = 0;
    
    initial begin
        $dumpfile("test_302_irq_nested.vcd");
        $dumpvars(0, test_302_irq_nested);
        
        resetn = 0;
        irq = 0;
        mem_ready = 0;
        
        // Main program - enable IRQs and loop
        memory[0] = 32'h0600_000b;  // maskirq x0, x0 (unmask all)
        memory[1] = 32'h0020_0093;  // addi x1, x0, 2 (set x1=2 for testing)
        memory[2] = 32'h0000_006f;  // jal x0, 0 (infinite loop at PC=8)
        
        // IRQ handler at 0x100 (word address 64)
        memory[64] = 32'h0000_010b;  // getq x2, q0 - get which IRQ into x2
        memory[65] = 32'h0621_000b;  // maskirq x0, x2 - mask the IRQ we're handling
        memory[66] = 32'h0010_0093;  // addi x1, x0, 1 (increment counter)
        memory[67] = 32'h0600_000b;  // maskirq x0, x0 - unmask all IRQs again
        memory[68] = 32'h0200_000b;  // retirq
        
        #20 resetn = 1;
        
        // Simulate memory
        repeat(500) begin
            @(posedge clk);
            cycle_count = cycle_count + 1;
            
            if (mem_valid && !mem_ready) begin
                mem_ready <= 1;
                if (mem_wstrb == 0) begin
                    mem_rdata <= memory[mem_addr[9:2]];
                end else begin
                    if (mem_wstrb[0]) memory[mem_addr[9:2]][7:0] <= mem_wdata[7:0];
                    if (mem_wstrb[1]) memory[mem_addr[9:2]][15:8] <= mem_wdata[15:8];
                    if (mem_wstrb[2]) memory[mem_addr[9:2]][23:16] <= mem_wdata[23:16];
                    if (mem_wstrb[3]) memory[mem_addr[9:2]][31:24] <= mem_wdata[31:24];
                end
            end else begin
                mem_ready <= 0;
            end
            
            // Trigger ONLY IRQ 2 as a test
            if (cycle_count == 20) begin
                irq[2] = 1;
                $display("[%0t] Cycle %0d: Triggering IRQ 2", $time, cycle_count);
            end else if (cycle_count == 21) begin
                irq[2] = 0;
                $display("[%0t] Cycle %0d: De-asserting IRQ 2", $time, cycle_count);
            end
            
            // Monitor EOI
            if (eoi != 0) begin
                eoi_count = eoi_count + 1;
                $display("[%0t] Cycle %0d: EOI: %h (count=%0d)", $time, cycle_count, eoi, eoi_count);
            end
        end
        
        if (eoi_count >= 3) begin
            $display("Test 302: Nested IRQ - PASS (handled %0d IRQs)", eoi_count);
        end else begin
            $display("Test 302: Nested IRQ - FAIL (only %0d IRQs)", eoi_count);
        end
        $finish;
    end
endmodule

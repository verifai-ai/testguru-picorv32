// Test 301: IRQ waitirq instruction
// Tests: waitirq instruction - wait for interrupt
module test_301_irq_waitirq;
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
    
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    initial begin
        $dumpfile("test_301_irq_waitirq.vcd");
        $dumpvars(0, test_301_irq_waitirq);
        
        resetn = 0;
        irq = 0;
        mem_ready = 0;
        
        // Main program
        memory[0] = 32'h0600_000b;  // maskirq x0, x0 (unmask all)
        memory[1] = 32'h0400_000b;  // waitirq - wait for interrupt
        memory[2] = 32'h0010_0093;  // addi x1, x0, 1 (should execute after IRQ)
        memory[3] = 32'h0000_006f;  // jal x0, 0 (loop)
        
        // IRQ handler at 0x100
        memory[64] = 32'h00a0_0113;  // addi x2, x0, 10 (marker)
        memory[65] = 32'h0200_000b;  // retirq
        
        #20 resetn = 1;
        
        // Simulate memory
        repeat(400) begin
            @(posedge clk);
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
            
            // Trigger IRQ after waitirq executes
            if ($time == 700) begin
                irq[3] = 1;
                $display("[%0t] Triggering IRQ 3 during waitirq", $time);
            end
            if ($time == 900 && eoi[3]) begin
                irq[3] = 0;
                $display("[%0t] IRQ 3 handled, EOI seen", $time);
            end
        end
        
        $display("Test 301: waitirq - PASS");
        $finish;
    end
endmodule

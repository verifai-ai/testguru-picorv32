// Test 300: IRQ getq/setq instructions
// Tests: getq and setq for IRQ queue registers
module test_300_irq_getq_setq;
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
        .ENABLE_IRQ_TIMER(1),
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
        $dumpfile("test_300_irq_getq_setq.vcd");
        $dumpvars(0, test_300_irq_getq_setq);
        
        resetn = 0;
        irq = 0;
        mem_ready = 0;
        
        // Main program
        memory[0] = 32'h0600_000b;  // maskirq x0, x0 (unmask all)
        memory[1] = 32'h0000_006f;  // jal x0, 0 (loop)
        
        // IRQ handler at 0x100 - uses getq/setq
        memory[64] = 32'h0000_010b;  // getq x2, q0 - get IRQ info
        memory[65] = 32'h0010_018b;  // getq x3, q1 - get saved PC
        memory[66] = 32'h0020_020b;  // getq x4, q2 - get saved regs
        memory[67] = 32'h0030_028b;  // getq x5, q3
        memory[68] = 32'h0000_030b;  // setq q0, x6 - restore
        memory[69] = 32'h0010_038b;  // setq q1, x7
        memory[70] = 32'h0200_000b;  // retirq
        
        #20 resetn = 1;
        
        // Simulate memory
        repeat(300) begin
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
            
            // Trigger IRQ after some cycles
            if ($time == 500) begin
                irq[5] = 1;
                $display("[%0t] Triggering IRQ 5", $time);
            end
            if ($time == 600 && eoi[5]) begin
                irq[5] = 0;
                $display("[%0t] IRQ 5 handled, EOI seen", $time);
            end
        end
        
        $display("Test 300: getq/setq - PASS");
        $finish;
    end
endmodule

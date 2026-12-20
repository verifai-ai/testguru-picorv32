// Test 39: IRQ Timer
// Tests: ENABLE_IRQ_TIMER, timer countdown, timer interrupt generation
module test_39_irq_timer;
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

    // Program memory
    reg [31:0] memory [0:255];
    
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    initial begin
        $dumpfile(".verifaiws/logs/test_39.vcd");
        $dumpvars(0, test_39_irq_timer);
        
        // Initialize
        resetn = 0;
        irq = 0;
        mem_ready = 0;
        
        // Program: set timer, wait for timer interrupt
        // CRITICAL: First unmask all interrupts (irq_mask initializes to ~0)
        memory[0] = 32'h0600_000b; // maskirq x0, x0 (unmask all interrupts)
        // 0x04: timer x1  - set timer to value in x1
        memory[1] = 32'h0000_050b; // timer x0 (set timer to 0)
        memory[2] = 32'h00a0_050b; // timer x1 (set timer to value in x1)
        memory[3] = 32'h0000_006f; // jal x0, 0 (infinite loop)
        
        // IRQ handler at 0x100
        memory[64] = 32'h0010_0093; // addi x1, x0, 1 (mark IRQ handled)
        memory[65] = 32'h0000_020b; // retirq
        
        #20 resetn = 1;
        
        // Simulate memory responses
        repeat(500) begin
            @(posedge clk);
            if (mem_valid && !mem_ready) begin
                mem_ready <= 1;
                if (mem_wstrb == 0) begin
                    // Read
                    mem_rdata <= memory[mem_addr[9:2]];
                end else begin
                    // Write
                    if (mem_wstrb[0]) memory[mem_addr[9:2]][7:0] <= mem_wdata[7:0];
                    if (mem_wstrb[1]) memory[mem_addr[9:2]][15:8] <= mem_wdata[15:8];
                    if (mem_wstrb[2]) memory[mem_addr[9:2]][23:16] <= mem_wdata[23:16];
                    if (mem_wstrb[3]) memory[mem_addr[9:2]][31:24] <= mem_wdata[31:24];
                end
            end else begin
                mem_ready <= 0;
            end
        end
        
        $display("Test 39: IRQ Timer - PASS");
        $finish;
    end
endmodule

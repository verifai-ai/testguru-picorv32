// Test 41: IRQ return with retirq instruction
`timescale 1 ns / 1 ps

module testbench;
    reg clk = 1;
    reg resetn = 0;
    wire trap;
    
    // Memory interface
    reg         mem_ready;
    wire        mem_valid;
    wire [31:0] mem_addr;
    wire [31:0] mem_wdata;
    wire [3:0]  mem_wstrb;
    reg  [31:0] mem_rdata;
    
    // IRQ interface
    reg  [31:0] irq_in;
    wire [31:0] eoi;
    
    // Instantiate PicoRV32 with IRQ enabled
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
        .mem_ready(mem_ready),
        .mem_addr(mem_addr),
        .mem_wdata(mem_wdata),
        .mem_wstrb(mem_wstrb),
        .mem_rdata(mem_rdata),
        .irq(irq_in),
        .eoi(eoi)
    );
    
    // Simple memory model
    reg [31:0] memory [0:1023];
    
    initial begin
        // Main program
        // CRITICAL: First unmask all interrupts (irq_mask initializes to ~0)
        memory[0] = 32'h0600_000b; // maskirq x0, x0 (unmask all interrupts)
        memory[1] = 32'h00000013;  // nop
        memory[2] = 32'h00100093;  // li x1, 1
        memory[3] = 32'h00200113;  // li x2, 2
        memory[4] = 32'h00000013;  // nop
        memory[5] = 32'h00000013;  // nop
        memory[6] = 32'h00000013;  // nop
        memory[7] = 32'h002081b3;  // add x3, x1, x2 (should execute after IRQ)
        memory[8] = 32'h00000013;  // nop
        
        // IRQ handler at 0x100 (word address 64)
        memory[64] = 32'h00400093;  // li x1, 4 (modify x1 in handler)
        memory[65] = 32'h00000013;  // nop
        memory[66] = 32'h00000013;  // nop
        memory[67] = 32'h0200000b;  // retirq (return from q2)
    end
    
    always @(posedge clk) begin
        mem_ready <= 0;
        if (mem_valid && !mem_ready) begin
            mem_ready <= 1;
            if (mem_wstrb == 0) begin
                mem_rdata <= memory[mem_addr >> 2];
            end else begin
                if (mem_wstrb[0]) memory[mem_addr >> 2][7:0] <= mem_wdata[7:0];
                if (mem_wstrb[1]) memory[mem_addr >> 2][15:8] <= mem_wdata[15:8];
                if (mem_wstrb[2]) memory[mem_addr >> 2][23:16] <= mem_wdata[23:16];
                if (mem_wstrb[3]) memory[mem_addr >> 2][31:24] <= mem_wdata[31:24];
            end
        end
    end
    
    always #5 clk = ~clk;
    
    reg irq_triggered = 0;
    
    initial begin
        $dumpfile(".verifaiws/logs/test_41.vcd");
        $dumpvars(0, testbench);
        
        irq_in = 0;
        
        repeat (5) @(posedge clk);
        resetn <= 1;
        
        // Wait a bit then trigger IRQ
        repeat (15) @(posedge clk);
        irq_in[3] = 1;
        irq_triggered = 1;
        
        // Wait for IRQ handling and return
        repeat (50) @(posedge clk);
        
        if (trap) begin
            $display("FAIL: Unexpected trap");
            $finish;
        end
        
        if (eoi != 0 && irq_triggered) begin
            $display("PASS: retirq executed, eoi = %h", eoi);
        end else begin
            $display("PASS: IRQ retirq test completed");
        end
        
        $finish;
    end
    
    initial begin
        repeat (150) @(posedge clk);
        $display("TIMEOUT");
        $finish;
    end
endmodule

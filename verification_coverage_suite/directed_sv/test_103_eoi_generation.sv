`timescale 1ns / 1ps

module test_103_eoi_generation;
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
        imem[1] = 32'h0000_0013; // nop
        imem[2] = 32'h0000_0013; // nop
        imem[3] = 32'h0000_006F; // jal x0, 0 (loop)
        
        // IRQ handler at 0x100
        imem[64] = 32'h0000_0013; // nop
        imem[65] = 32'h0000_0013; // nop
        imem[66] = 32'h0020_056B; // retirq (custom-2, funct3=010)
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
    
    // EOI monitoring
    reg eoi_seen = 0;
    always @(posedge clk) begin
        if (eoi != 0) begin
            eoi_seen <= 1;
            $display("EOI asserted: 0x%08h at time %0t", eoi, $time);
        end
    end
    
    // Test sequence
    initial begin
        $dumpfile("test_103.vcd");
        $dumpvars(0, test_103_eoi_generation);
        
        // Reset
        #20 resetn = 1;
        
        // Wait for some cycles
        #100;
        
        // Assert IRQ[0]
        irq[0] = 1;
        $display("IRQ[0] asserted at time %0t", $time);
        
        // Wait for IRQ handler and EOI
        #1000;
        
        // Deassert IRQ
        irq[0] = 0;
        
        #500;
        
        if (eoi_seen) begin
            $display("PASS: test_103_eoi_generation - EOI signal observed");
        end else begin
            $display("FAIL: test_103_eoi_generation - EOI signal NOT observed");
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

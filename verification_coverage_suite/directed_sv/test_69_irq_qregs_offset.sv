`timescale 1ns / 1ps

// Test 69: IRQ QREGS offset mechanism
// Tests latched_rd modification with irqregs_offset during IRQ state machine
module test_69_irq_qregs_offset;
    reg clk = 0;
    reg resetn = 0;
    
    wire        mem_valid;
    wire        mem_instr;
    reg         mem_ready;
    wire [31:0] mem_addr;
    wire [31:0] mem_wdata;
    wire [3:0]  mem_wstrb;
    reg  [31:0] mem_rdata;
    
    wire [31:0] irq;
    wire [31:0] eoi;
    
    reg [31:0] irq_source = 0;
    assign irq = irq_source;
    
    reg [31:0] memory [0:1023];
    
    picorv32 #(
        .ENABLE_IRQ(1),
        .ENABLE_IRQ_QREGS(1),
        .ENABLE_IRQ_TIMER(1),
        .PROGADDR_IRQ(32'h0000_0100),
        .STACKADDR(32'h0000_0400)
    ) uut (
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
    
    always #5 clk = ~clk;
    
    integer i;
    initial begin
        for (i = 0; i < 1024; i = i + 1)
            memory[i] = 32'h00000013; // NOP
        
        // Main program - use Q registers
        memory[0] = 32'h0600_000b;  // maskirq x0, x0 (unmask all)
        memory[1] = 32'h00100093;   // addi x1, x0, 1
        memory[2] = 32'h00200113;   // addi x2, x0, 2
        memory[3] = 32'h0020_800B;  // setq q0, x1
        memory[4] = 32'h0021_000B;  // setq q1, x2
        memory[5] = 32'h00300193;   // addi x3, x0, 3
        memory[6] = 32'h0000006F;   // jal x0, 0 (loop)
        
        // IRQ handler - access Q registers
        memory[64] = 32'h0020_050B;  // getq x10, q0
        memory[65] = 32'h0020_858B;  // getq x11, q1
        memory[66] = 32'h00a58633;   // add x12, x11, x10
        memory[67] = 32'h0061_800B;  // setq q3, x12
        memory[68] = 32'h0c000073;   // retirq
        
        $dumpfile(".verifaiws/logs/test_69.vcd");
        $dumpvars(0, test_69_irq_qregs_offset);
        
        resetn = 0;
        mem_ready = 0;
        repeat(5) @(posedge clk);
        resetn = 1;
        
        repeat(25) @(posedge clk);
        
        // Trigger IRQ to test Q register save/restore with offset
        irq_source = 32'h0000_0010; // IRQ 4
        $display("Time %0t: IRQ triggered to test irqregs_offset", $time);
        
        repeat(60) @(posedge clk);
        
        irq_source = 32'h0000_0000;
        repeat(20) @(posedge clk);
        
        $display("Test 69 (IRQ QREGS Offset) completed");
        $finish;
    end
    
    // Memory interface
    always @(posedge clk) begin
        mem_ready <= 0;
        if (mem_valid && !mem_ready) begin
            if (|mem_wstrb) begin
                if (mem_wstrb[0]) memory[mem_addr[11:2]][7:0]   <= mem_wdata[7:0];
                if (mem_wstrb[1]) memory[mem_addr[11:2]][15:8]  <= mem_wdata[15:8];
                if (mem_wstrb[2]) memory[mem_addr[11:2]][23:16] <= mem_wdata[23:16];
                if (mem_wstrb[3]) memory[mem_addr[11:2]][31:24] <= mem_wdata[31:24];
            end else begin
                mem_rdata <= memory[mem_addr[11:2]];
            end
            mem_ready <= 1;
        end
    end
endmodule

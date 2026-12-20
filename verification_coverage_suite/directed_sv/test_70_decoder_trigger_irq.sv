`timescale 1ns / 1ps

// Test 70: Decoder trigger with IRQ timing
// Tests the decoder_trigger && !irq_active && !irq_delay condition
module test_70_decoder_trigger_irq;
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
    integer cycle_count = 0;
    
    picorv32 #(
        .ENABLE_IRQ(1),
        .ENABLE_IRQ_QREGS(1),
        .PROGADDR_IRQ(32'h0000_0100)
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
    always @(posedge clk) cycle_count <= cycle_count + 1;
    
    // Monitor EOI
    always @(posedge clk) begin
        if (eoi != 0)
            $display("Cycle %0d: EOI %h", cycle_count, eoi);
    end
    
    integer i;
    initial begin
        for (i = 0; i < 1024; i = i + 1)
            memory[i] = 32'h00000013; // NOP
        
        // Main program
        memory[0] = 32'h0600_000b;  // maskirq x0, x0 (unmask all)
        memory[1] = 32'h00100093;   // addi x1, x0, 1
        memory[2] = 32'h00108093;   // addi x1, x1, 1
        memory[3] = 32'h00108093;   // addi x1, x1, 1
        memory[4] = 32'h00108093;   // addi x1, x1, 1
        memory[5] = 32'h00108093;   // addi x1, x1, 1
        memory[6] = 32'h0000006F;   // jal x0, 0 (loop)
        
        // IRQ handler - short
        memory[64] = 32'h00100513;  // addi x10, x0, 1
        memory[65] = 32'h0c000073;  // retirq
        
        $dumpfile(".verifaiws/logs/test_70.vcd");
        $dumpvars(0, test_70_decoder_trigger_irq);
        
        resetn = 0;
        mem_ready = 0;
        repeat(5) @(posedge clk);
        resetn = 1;
        
        repeat(15) @(posedge clk);
        
        // Trigger IRQ during instruction decode
        irq_source = 32'h0000_0002; // IRQ 1
        $display("Cycle %0d: IRQ triggered during decode", cycle_count);
        
        repeat(50) @(posedge clk);
        
        // Clear and trigger another
        irq_source = 32'h0000_0000;
        repeat(10) @(posedge clk);
        
        irq_source = 32'h0000_0004; // IRQ 2
        $display("Cycle %0d: Second IRQ triggered", cycle_count);
        
        repeat(50) @(posedge clk);
        
        irq_source = 32'h0000_0000;
        repeat(10) @(posedge clk);
        
        $display("Test 70 (Decoder Trigger IRQ) completed");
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

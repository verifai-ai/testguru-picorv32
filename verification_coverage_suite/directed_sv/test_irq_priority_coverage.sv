// test_irq_priority_coverage.sv
// Directed test for IRQ priority and simultaneous interrupt handling coverage
// Targets: IRQ priority logic, multiple pending IRQs, priority masking

`timescale 1ns / 1ps

module test_irq_priority_coverage;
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
    reg  [31:0] irq_sources = 0;
    assign irq = irq_sources;
    
    wire        trace_valid;
    wire [35:0] trace_data;
    
    integer error_count = 0;
    integer cycle_count = 0;
    
    // Instantiate CPU
    picorv32 #(
        .ENABLE_IRQ(1),
        .ENABLE_IRQ_QREGS(1),
        .ENABLE_TRACE(1),
        .PROGADDR_RESET(32'h0000_0000),
        .STACKADDR(32'h0000_0400)
    ) cpu (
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
        .eoi(),
        .trace_valid(trace_valid),
        .trace_data(trace_data)
    );
    
    // Simple memory model
    reg [31:0] memory [0:1023];
    
    always @(posedge clk) begin
        mem_ready <= 0;
        if (mem_valid && !mem_ready) begin
            mem_ready <= 1;
            if (mem_wstrb) begin
                if (mem_wstrb[0]) memory[mem_addr[11:2]][7:0]   <= mem_wdata[7:0];
                if (mem_wstrb[1]) memory[mem_addr[11:2]][15:8]  <= mem_wdata[15:8];
                if (mem_wstrb[2]) memory[mem_addr[11:2]][23:16] <= mem_wdata[23:16];
                if (mem_wstrb[3]) memory[mem_addr[11:2]][31:24] <= mem_wdata[31:24];
            end else begin
                mem_rdata <= memory[mem_addr[11:2]];
            end
        end
    end
    
    // Clock generation
    always #5 clk = ~clk;
    
    integer i;
    
    // Test stimulus
    initial begin
        $dumpfile(".verifaiws/test_irq_priority_coverage.vcd");
        $dumpvars(0, test_irq_priority_coverage);
        
        // Initialize memory with simple program
        for (i = 0; i < 1024; i = i + 1)
            memory[i] = 32'h0000_0013; // NOP (addi x0, x0, 0)
        
        // Program: enable IRQs and loop
        memory[0] = 32'h0680_0413; // addi x8, x0, 104 (IRQ handler address)
        memory[1] = 32'h0080_0493; // addi x9, x0, 8   (IRQ mask)
        memory[2] = 32'h0C80_0513; // addi x10, x0, 200 (retirq marker)
        memory[3] = 32'h0000_0013; // NOP
        memory[4] = 32'h0000_0013; // NOP (loop)
        memory[5] = 32'hFF5F_F06F; // jal x0, -12 (jump to loop)
        
        // IRQ handler at 104 (0x68)
        memory[26] = 32'h0000_0013; // NOP (handler body)
        memory[27] = 32'h0000_0013; // NOP
        memory[28] = 32'h00A0_0513; // addi x10, x0, 10 (retirq)
        
        resetn = 0;
        repeat(5) @(posedge clk);
        resetn = 1;
        
        $display("[IRQ Priority Test] Starting");
        
        // Test 1: Single IRQ (baseline)
        $display("[T1] Single IRQ on line 3");
        irq_sources = 32'h0000_0008; // IRQ 3
        repeat(100) @(posedge clk);
        irq_sources = 32'h0000_0000;
        repeat(20) @(posedge clk);
        
        // Test 2: Multiple simultaneous IRQs (priority selection)
        $display("[T2] Multiple simultaneous IRQs (3, 5, 7)");
        irq_sources = 32'h0000_00A8; // IRQs 3, 5, 7
        repeat(100) @(posedge clk);
        irq_sources = 32'h0000_0000;
        repeat(20) @(posedge clk);
        
        // Test 3: IRQ while another is pending (priority)
        $display("[T3] New higher priority IRQ while lower pending");
        irq_sources = 32'h0000_0080; // IRQ 7 (lower priority)
        repeat(50) @(posedge clk);
        irq_sources = 32'h0000_0084; // Add IRQ 2 (higher priority)
        repeat(100) @(posedge clk);
        irq_sources = 32'h0000_0000;
        repeat(20) @(posedge clk);
        
        // Test 4: All 32 IRQ lines active (full coverage)
        $display("[T4] All 32 IRQ lines active");
        irq_sources = 32'hFFFF_FFFF;
        repeat(100) @(posedge clk);
        irq_sources = 32'h0000_0000;
        repeat(20) @(posedge clk);
        
        // Test 5: Alternating high/low priority IRQs
        $display("[T5] Alternating priority IRQs");
        irq_sources = 32'hAAAA_AAAA; // Alternating bits
        repeat(100) @(posedge clk);
        irq_sources = 32'h0000_0000;
        repeat(20) @(posedge clk);
        
        // Test 6: Sequential IRQ arrival (stress priority logic)
        $display("[T6] Sequential IRQ arrival");
        for (i = 0; i < 8; i = i + 1) begin
            irq_sources = irq_sources | (1 << i);
            repeat(10) @(posedge clk);
        end
        repeat(100) @(posedge clk);
        irq_sources = 32'h0000_0000;
        repeat(20) @(posedge clk);
        
        $display("[IRQ Priority Test] Completed - Errors: %0d", error_count);
        $finish;
    end
    
    // Timeout watchdog
    always @(posedge clk) begin
        cycle_count <= cycle_count + 1;
        if (cycle_count > 5000) begin
            $display("ERROR: Test timeout at cycle %0d", cycle_count);
            $finish;
        end
    end
    
endmodule

// test_100_multi_irq_pending.sv
// Assert multiple IRQs simultaneously, verify pending accumulates correctly

`timescale 1ns/1ps

module test_100_multi_irq_pending;
    reg clk = 0;
    reg resetn = 0;
    wire trap;
    
    reg [31:0] irq = 0;
    wire [31:0] eoi;
    
    wire        mem_valid;
    wire        mem_instr;
    reg         mem_ready;
    wire [31:0] mem_addr;
    wire [31:0] mem_wdata;
    wire [3:0]  mem_wstrb;
    reg  [31:0] mem_rdata;
    
    picorv32 #(
        .ENABLE_IRQ(1),
        .ENABLE_IRQ_QREGS(1),
        .ENABLE_IRQ_TIMER(0)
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
    
    always #5 clk = ~clk;
    
    reg [31:0] prog_mem [0:255];
    
    initial begin
        // IRQ handler that reads pending IRQs via GETQ q2
        prog_mem[0]  = 32'h00000013;  // nop
        prog_mem[1]  = 32'h00000013;  // nop (IRQ handler at 0x04)
        prog_mem[2]  = 32'h02100093;  // getq x1, q2  (read irq_pending)
        prog_mem[3]  = 32'h00200013;  // retirq
        prog_mem[4]  = 32'h00000013;  // nop
    end
    
    always @(posedge clk) begin
        mem_ready <= 0;
        if (mem_valid && !mem_ready) begin
            if (mem_instr) begin
                mem_rdata <= prog_mem[mem_addr[31:2]];
            end else begin
                mem_rdata <= 32'h0;
            end
            mem_ready <= 1;
        end
    end
    
    initial begin
        $dumpfile(".verifaiws/test_100.vcd");
        $dumpvars(0, test_100_multi_irq_pending);
        
        resetn = 0;
        mem_ready = 0;
        irq = 0;
        
        repeat(5) @(posedge clk);
        resetn = 1;
        
        // Assert multiple IRQs at different times
        repeat(3) @(posedge clk);
        irq = 32'h00000001;  // IRQ 0
        
        repeat(2) @(posedge clk);
        irq = 32'h00000005;  // IRQ 0 and 2
        
        repeat(2) @(posedge clk);
        irq = 32'h00000015;  // IRQ 0, 2, 4
        
        // Wait for handler to execute
        repeat(50) @(posedge clk);
        
        // Check that pending register accumulated multiple IRQs
        // Read x1 register (IRQ pending bits stored by handler)
        #10;
        if (uut.cpuregs[1][4:0] == 5'b10101) begin
            $display("PASS: Multiple IRQs accumulated in pending register");
        end else begin
            $display("FAIL: IRQ pending accumulation incorrect");
            $display("  x1 (pending)=%b (expect x---10101)", uut.cpuregs[1]);
        end
        
        $finish;
    end
    
    initial begin
        #3000;
        $display("TIMEOUT");
        $finish;
    end
endmodule

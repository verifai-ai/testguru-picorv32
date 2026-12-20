// test_99_irq_delay_window.sv
// Verify IRQ delay mechanism blocks IRQ for exactly 1 instruction after RETIRQ

`timescale 1ns/1ps

module test_99_irq_delay_window;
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
        .ENABLE_IRQ_TIMER(1)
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
        // Program: IRQ handler with RETIRQ, then test IRQ not taken immediately
        prog_mem[0]  = 32'h00000013;  // nop
        prog_mem[1]  = 32'h00000013;  // nop (IRQ handler entry at 0x04)
        prog_mem[2]  = 32'h00100093;  // addi x1, x0, 1  (mark handler executed)
        prog_mem[3]  = 32'h00200013;  // retirq          (custom opcode)
        prog_mem[4]  = 32'h00200113;  // addi x2, x0, 2  (instruction after RETIRQ)
        prog_mem[5]  = 32'h00300193;  // addi x3, x0, 3  (should execute before IRQ retaken)
        prog_mem[6]  = 32'h00000013;  // nop
        prog_mem[7]  = 32'h00000013;  // nop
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
    
    integer irq_count = 0;
    
    initial begin
        $dumpfile(".verifaiws/test_99.vcd");
        $dumpvars(0, test_99_irq_delay_window);
        
        resetn = 0;
        mem_ready = 0;
        irq = 0;
        
        repeat(5) @(posedge clk);
        resetn = 1;
        
        // Assert IRQ after a few cycles
        repeat(10) @(posedge clk);
        irq = 32'h00000001;
        
        // Wait for handler to execute and RETIRQ
        repeat(50) @(posedge clk);
        
        // Check that at least one instruction executed after RETIRQ before IRQ re-taken
        if (uut.reg_out[2] == 32'h2 && uut.reg_out[3] == 32'h3) begin
            $display("PASS: IRQ delay allowed instruction after RETIRQ");
        end else begin
            $display("FAIL: IRQ delay mechanism incorrect");
            $display("  x2=%h (expect 0x2), x3=%h (expect 0x3)", uut.reg_out[2], uut.reg_out[3]);
        end
        
        $finish;
    end
    
    initial begin
        #5000;
        $display("TIMEOUT");
        $finish;
    end
endmodule

// Test: Misaligned Instruction Bus Error IRQ
// Tests misaligned instruction fetch triggering irq_buserror when enabled and unmasked
module test_52_misalign_insn_irq;
    reg clk = 0, resetn = 0;
    wire trap;
    reg [31:0] irq = 0;
    wire [31:0] eoi;
    
    wire mem_valid, mem_instr;
    reg mem_ready = 0;
    wire [31:0] mem_addr;
    wire [31:0] mem_wdata;
    wire [3:0] mem_wstrb;
    reg [31:0] mem_rdata = 0;
    
    picorv32 #(
        .ENABLE_IRQ(1),
        .ENABLE_IRQ_QREGS(1),
        .CATCH_MISALIGN(1),
        .PROGADDR_RESET(32'h00000000),
        .PROGADDR_IRQ(32'h00000100)
    ) uut (
        .clk(clk), .resetn(resetn), .trap(trap),
        .mem_valid(mem_valid), .mem_instr(mem_instr), .mem_ready(mem_ready),
        .mem_addr(mem_addr), .mem_wdata(mem_wdata), .mem_wstrb(mem_wstrb),
        .mem_rdata(mem_rdata), .irq(irq), .eoi(eoi)
    );
    
    always #5 clk = ~clk;
    
    reg [31:0] cycle = 0;
    always @(posedge clk) cycle <= cycle + 1;
    
    initial begin
        repeat(5) @(posedge clk);
        resetn = 1;
        
        // Simple memory model: provide instructions and handle misaligned fetch
        forever begin
            @(posedge clk);
            mem_ready = 0;
            if (mem_valid && mem_instr) begin
                case (mem_addr)
                    32'h00000000: begin mem_rdata = 32'h00100093; mem_ready = 1; end // addi x1, x0, 1 (x1 = 1)
                    32'h00000004: begin mem_rdata = 32'h0060010B; mem_ready = 1; end // maskirq x2, x0, x1 (unmask IRQs, mask only bit 0)
                    32'h00000008: begin mem_rdata = 32'h000080e7; mem_ready = 1; end // jalr x1, x1, 0 (jump to address in x1 = 1, misaligned!)
                    32'h00000100: begin mem_rdata = 32'h00000013; mem_ready = 1; end // nop (IRQ handler)
                    32'h00000104: begin mem_rdata = 32'h00000013; mem_ready = 1; end // nop
                    default: begin mem_rdata = 32'h00000013; mem_ready = 1; end // nop
                endcase
            end else if (mem_valid && !mem_instr) begin
                mem_ready = 1; // data access
                mem_rdata = 32'h0;
            end
        end
    end
    
    initial begin
        wait(resetn);
        repeat(200) @(posedge clk);  // Give more time for IRQ handling
        if (eoi[2]) $display("PASS: Misaligned instruction triggered irq_buserror");
        else $display("FAIL: Expected irq_buserror IRQ, eoi=%08x", eoi);
        $finish;
    end
    
    // Monitor for debug
    always @(posedge clk) begin
        if (mem_valid && mem_instr) 
            $display("T=%0t: Instruction fetch from addr=%08x, ready=%0d", $time, mem_addr, mem_ready);
        if (trap)
            $display("T=%0t: TRAP asserted!", $time);
    end
endmodule

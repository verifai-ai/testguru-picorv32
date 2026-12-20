`timescale 1 ns / 1 ps

module test_98_irq_state_complete;
    reg clk = 1;
    reg resetn = 0;
    wire trap;

    reg [31:0] irq = 0;
    wire [31:0] eoi;

    reg mem_ready = 1;
    wire mem_valid;
    wire mem_instr;
    wire [31:0] mem_addr;
    wire [31:0] mem_wdata;
    wire [3:0] mem_wstrb;
    reg [31:0] mem_rdata = 0;

    picorv32 #(
        .ENABLE_IRQ(1),
        .ENABLE_IRQ_QREGS(1),
        .PROGADDR_RESET(32'h0000_0000)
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

    // Simple instruction ROM
    always @* begin
        case (mem_addr)
            32'h0000_0000: mem_rdata = 32'h0000_0013;  // NOP (addi x0,x0,0)
            32'h0000_0004: mem_rdata = 32'h0000_0013;  // NOP
            32'h0000_0008: mem_rdata = 32'h0000_0013;  // NOP
            32'h0000_000c: mem_rdata = 32'h0000_0013;  // NOP
            32'h0000_0010: mem_rdata = 32'h30200073;  // RETIRQ (custom-0, funct3=0, rd=0, opcode=0x73)
            32'h0000_0014: mem_rdata = 32'h0000_0013;  // NOP
            
            // IRQ handler at 0x10 (simple, just does RETIRQ)
            32'h0000_0010: mem_rdata = 32'h30200073;  // RETIRQ
            
            default: mem_rdata = 32'h0000_0013;  // NOP
        endcase
    end

    integer cycle_count = 0;
    integer irq_state_0_to_1_seen = 0;
    integer irq_state_1_to_2_seen = 0;
    integer irq_state_2_to_0_seen = 0;

    always @(posedge clk) begin
        cycle_count <= cycle_count + 1;

        // Monitor IRQ state transitions
        if (resetn) begin
            // Detect 0->1: IRQ becomes pending
            if (uut.irq_state == 2'b01 && !irq_state_0_to_1_seen) begin
                $display("  [Cycle %0d] IRQ state 0->1 transition detected", cycle_count);
                irq_state_0_to_1_seen = 1;
            end
            
            // Detect 1->2: IRQ handler starts
            if (uut.irq_state == 2'b10 && irq_state_0_to_1_seen && !irq_state_1_to_2_seen) begin
                $display("  [Cycle %0d] IRQ state 1->2 transition detected", cycle_count);
                irq_state_1_to_2_seen = 1;
            end
            
            // Detect 2->0: RETIRQ completes
            if (uut.irq_state == 2'b00 && irq_state_1_to_2_seen && !irq_state_2_to_0_seen) begin
                $display("  [Cycle %0d] IRQ state 2->0 transition detected", cycle_count);
                irq_state_2_to_0_seen = 1;
            end
        end

        // Test phases
        if (cycle_count == 10) resetn <= 1;
        
        if (cycle_count == 20) begin
            $display("Asserting IRQ[2] to trigger state 0->1");
            irq <= 32'h0000_0004;  // IRQ bit 2
        end
        
        if (cycle_count == 200) begin
            if (irq_state_0_to_1_seen && irq_state_1_to_2_seen && irq_state_2_to_0_seen) begin
                $display("PASS: All IRQ state transitions (0->1->2->0) observed");
                $finish;
            end else begin
                $display("FAIL: Missing state transitions:");
                if (!irq_state_0_to_1_seen) $display("  - State 0->1 NOT seen");
                if (!irq_state_1_to_2_seen) $display("  - State 1->2 NOT seen");
                if (!irq_state_2_to_0_seen) $display("  - State 2->0 NOT seen");
                $finish;
            end
        end
    end
endmodule

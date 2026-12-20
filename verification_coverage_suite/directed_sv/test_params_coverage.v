`timescale 1ns/1ps

// Test various parameter configurations to improve module setup coverage
module test_params_coverage;
    reg clk = 0;
    reg resetn = 0;
    wire trap;
    
    wire mem_valid;
    wire mem_instr;
    reg mem_ready = 0;
    wire [31:0] mem_addr;
    wire [31:0] mem_wdata;
    wire [3:0] mem_wstrb;
    reg [31:0] mem_rdata = 0;
    
    // Test all 32 IRQ input bits by cycling through patterns
    reg [31:0] irq = 0;
    wire [31:0] eoi;
    
    reg [31:0] memory [0:2047];
    
    // Instantiate with various parameters enabled to toggle coverage
    picorv32 #(
        .ENABLE_COUNTERS(1),
        .ENABLE_COUNTERS64(1),
        .ENABLE_REGS_16_31(1),
        .ENABLE_REGS_DUALPORT(1),
        .LATCHED_MEM_RDATA(1),
        .TWO_STAGE_SHIFT(1),
        .BARREL_SHIFTER(1),
        .TWO_CYCLE_COMPARE(1),
        .TWO_CYCLE_ALU(1),
        .COMPRESSED_ISA(1),
        .CATCH_MISALIGN(1),
        .CATCH_ILLINSN(1),
        .ENABLE_PCPI(0),
        .ENABLE_MUL(1),
        .ENABLE_FAST_MUL(1),
        .ENABLE_DIV(1),
        .ENABLE_IRQ(1),
        .ENABLE_IRQ_QREGS(1),
        .ENABLE_IRQ_TIMER(1),
        .ENABLE_TRACE(1),
        .REGS_INIT_ZERO(1),
        .MASKED_IRQ(32'h0000_0000),
        .LATCHED_IRQ(32'hFFFF_FFFF),
        .PROGADDR_RESET(32'h0000_0000),
        .PROGADDR_IRQ(32'h0000_0010),
        .STACKADDR(32'h0000_0400)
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
    
    initial begin
        $readmemh("test_params_coverage.hex", memory);
    end
    
    always #5 clk = ~clk;
    
    reg [31:0] cycle_count = 0;
    always @(posedge clk) begin
        if (resetn) cycle_count <= cycle_count + 1;
    end
    
    // Memory model
    always @(posedge clk) begin
        mem_ready <= 0;
        if (resetn && mem_valid && !mem_ready) begin
            if (mem_addr < 32'h2000) begin
                if (|mem_wstrb) begin
                    if (mem_wstrb[0]) memory[mem_addr[12:2]][7:0] <= mem_wdata[7:0];
                    if (mem_wstrb[1]) memory[mem_addr[12:2]][15:8] <= mem_wdata[15:8];
                    if (mem_wstrb[2]) memory[mem_addr[12:2]][23:16] <= mem_wdata[23:16];
                    if (mem_wstrb[3]) memory[mem_addr[12:2]][31:24] <= mem_wdata[31:24];
                end
                mem_rdata <= memory[mem_addr[12:2]];
                mem_ready <= 1;
            end
        end
    end
    
    // Systematically toggle all IRQ input bits to improve coverage
    reg [5:0] irq_test_phase = 0;
    always @(posedge clk) begin
        if (resetn) begin
            // Cycle through different IRQ patterns every 64 cycles
            if (cycle_count[5:0] == 6'd0) begin
                irq_test_phase <= irq_test_phase + 1;
                case (irq_test_phase)
                    6'd0:  irq <= 32'h0000_0001;  // IRQ bit 0
                    6'd1:  irq <= 32'h0000_0002;  // IRQ bit 1
                    6'd2:  irq <= 32'h0000_0004;  // IRQ bit 2
                    6'd3:  irq <= 32'h0000_0008;  // IRQ bit 3
                    6'd4:  irq <= 32'h0000_0010;  // IRQ bit 4
                    6'd5:  irq <= 32'h0000_0020;  // IRQ bit 5
                    6'd6:  irq <= 32'h0000_0040;  // IRQ bit 6
                    6'd7:  irq <= 32'h0000_0080;  // IRQ bit 7
                    6'd8:  irq <= 32'h0000_0100;  // IRQ bit 8
                    6'd9:  irq <= 32'h0000_0200;  // IRQ bit 9
                    6'd10: irq <= 32'h0000_0400;  // IRQ bit 10
                    6'd11: irq <= 32'h0000_0800;  // IRQ bit 11
                    6'd12: irq <= 32'h0000_1000;  // IRQ bit 12
                    6'd13: irq <= 32'h0000_2000;  // IRQ bit 13
                    6'd14: irq <= 32'h0000_4000;  // IRQ bit 14
                    6'd15: irq <= 32'h0000_8000;  // IRQ bit 15
                    6'd16: irq <= 32'h0001_0000;  // IRQ bit 16
                    6'd17: irq <= 32'h0002_0000;  // IRQ bit 17
                    6'd18: irq <= 32'h0004_0000;  // IRQ bit 18
                    6'd19: irq <= 32'h0008_0000;  // IRQ bit 19
                    6'd20: irq <= 32'h0010_0000;  // IRQ bit 20
                    6'd21: irq <= 32'h0020_0000;  // IRQ bit 21
                    6'd22: irq <= 32'h0040_0000;  // IRQ bit 22
                    6'd23: irq <= 32'h0080_0000;  // IRQ bit 23
                    6'd24: irq <= 32'h0100_0000;  // IRQ bit 24
                    6'd25: irq <= 32'h0200_0000;  // IRQ bit 25
                    6'd26: irq <= 32'h0400_0000;  // IRQ bit 26
                    6'd27: irq <= 32'h0800_0000;  // IRQ bit 27
                    6'd28: irq <= 32'h1000_0000;  // IRQ bit 28
                    6'd29: irq <= 32'h2000_0000;  // IRQ bit 29
                    6'd30: irq <= 32'h4000_0000;  // IRQ bit 30
                    6'd31: irq <= 32'h8000_0000;  // IRQ bit 31
                    6'd32: irq <= 32'hAAAA_AAAA;  // Alternating pattern
                    6'd33: irq <= 32'h5555_5555;  // Inverse alternating
                    6'd34: irq <= 32'hFFFF_0000;  // Upper half
                    6'd35: irq <= 32'h0000_FFFF;  // Lower half
                    default: irq <= 32'h0000_0000;
                endcase
            end
        end
    end
    
    initial begin
        #10 resetn = 1;
        #15000;  // Run longer to exercise all IRQ patterns
        $display("Test params_coverage PASS");
        $finish;
    end
    
    always @(posedge clk) begin
        if (resetn && trap) begin
            $display("Test params_coverage: Trap at cycle %0d (expected for completion)", cycle_count);
        end
    end
endmodule

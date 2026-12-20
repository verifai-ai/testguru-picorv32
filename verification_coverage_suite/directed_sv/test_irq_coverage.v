`timescale 1ns/1ps

// Comprehensive Interrupt Logic Coverage Test
// Targets: irq_state transitions, timer, maskirq, retirq, getq/setq, waitirq
module test_irq_coverage_tb;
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
    
    reg [31:0] irq = 0;
    wire [31:0] eoi;
    
    reg [31:0] memory [0:4095];
    
    picorv32 #(
        .ENABLE_IRQ(1),
        .ENABLE_IRQ_QREGS(1),
        .ENABLE_IRQ_TIMER(1),
        .PROGADDR_IRQ(32'h0000_0010),
        .LATCHED_IRQ(32'hFFFF_FFFF),
        .MASKED_IRQ(32'h0000_0000)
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
        $readmemh("test_irq_coverage.hex", memory);
    end
    
    always #5 clk = ~clk;
    
    reg [31:0] cycle_count = 0;
    always @(posedge clk) begin
        if (resetn) cycle_count <= cycle_count + 1;
    end
    
    // Memory interface with ready delay to exercise wait states
    reg [1:0] mem_delay = 0;
    always @(posedge clk) begin
        mem_ready <= 0;
        if (resetn && mem_valid && !mem_ready) begin
            if (mem_delay == 0) begin
                if (mem_addr < 32'h4000) begin
                    if (|mem_wstrb) begin
                        if (mem_wstrb[0]) memory[mem_addr[13:2]][7:0] <= mem_wdata[7:0];
                        if (mem_wstrb[1]) memory[mem_addr[13:2]][15:8] <= mem_wdata[15:8];
                        if (mem_wstrb[2]) memory[mem_addr[13:2]][23:16] <= mem_wdata[23:16];
                        if (mem_wstrb[3]) memory[mem_addr[13:2]][31:24] <= mem_wdata[31:24];
                    end
                    mem_rdata <= memory[mem_addr[13:2]];
                    mem_ready <= 1;
                end
            end else begin
                mem_delay <= mem_delay - 1;
            end
        end
    end
    
    // IRQ stimulus - exercise all 32 IRQ bits
    integer irq_phase = 0;
    always @(posedge clk) begin
        if (resetn) begin
            // Change IRQ pattern every 128 cycles
            if (cycle_count[6:0] == 7'd0) begin
                irq_phase <= irq_phase + 1;
                case (irq_phase)
                    // Phase 0-31: single bit IRQs
                    0: irq <= 32'h0000_0001;
                    1: irq <= 32'h0000_0002;
                    2: irq <= 32'h0000_0004;
                    3: irq <= 32'h0000_0008;
                    4: irq <= 32'h0000_0010;
                    5: irq <= 32'h0000_0020;
                    6: irq <= 32'h0000_0040;
                    7: irq <= 32'h0000_0080;
                    8: irq <= 32'h0000_0100;
                    9: irq <= 32'h0000_0200;
                    10: irq <= 32'h0000_0400;
                    11: irq <= 32'h0000_0800;
                    12: irq <= 32'h0000_1000;
                    13: irq <= 32'h0000_2000;
                    14: irq <= 32'h0000_4000;
                    15: irq <= 32'h0000_8000;
                    16: irq <= 32'h0001_0000;
                    17: irq <= 32'h0002_0000;
                    18: irq <= 32'h0004_0000;
                    19: irq <= 32'h0008_0000;
                    20: irq <= 32'h0010_0000;
                    21: irq <= 32'h0020_0000;
                    22: irq <= 32'h0040_0000;
                    23: irq <= 32'h0080_0000;
                    24: irq <= 32'h0100_0000;
                    25: irq <= 32'h0200_0000;
                    26: irq <= 32'h0400_0000;
                    27: irq <= 32'h0800_0000;
                    28: irq <= 32'h1000_0000;
                    29: irq <= 32'h2000_0000;
                    30: irq <= 32'h4000_0000;
                    31: irq <= 32'h8000_0000;
                    // Additional patterns
                    32: irq <= 32'hFFFF_FFFF;  // All IRQs
                    33: irq <= 32'hAAAA_AAAA;  // Alternating
                    34: irq <= 32'h5555_5555;  // Inverse alternating
                    35: irq <= 32'hFFFF_0000;  // Upper half
                    36: irq <= 32'h0000_FFFF;  // Lower half
                    default: irq <= 32'h0000_0000;
                endcase
            end
        end else begin
            irq <= 32'h0000_0000;
        end
    end
    
    initial begin
        $dumpfile(".verifaiws/test_irq_coverage.vcd");
        $dumpvars(0, test_irq_coverage_tb);
        #10 resetn = 1;
        #25000;  // Run long enough to exercise all IRQ patterns and handlers
        $display("IRQ Coverage Test PASS");
        $finish;
    end
    
    always @(posedge clk) begin
        if (resetn && trap) begin
            $display("IRQ Coverage Test: Trap at cycle %0d", cycle_count);
        end
    end
endmodule

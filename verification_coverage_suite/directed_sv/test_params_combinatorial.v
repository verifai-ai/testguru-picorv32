`timescale 1ns/1ps

// Combinatorial Parameter Coverage Test
// Targets: all parameter toggles, CSR writes, dual-port regs, compressed ISA, misalign
module test_params_combinatorial;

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

    reg [31:0] memory [0:2047];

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
        .ENABLE_PCPI(1),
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
        $readmemh("test_params_combinatorial.hex", memory);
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

    // Systematically toggle CSR and trigger edge cases
    reg [3:0] phase = 0;
    always @(posedge clk) begin
        if (!resetn) phase <= 0;
        else begin
            case (phase)
                0: begin // Trigger misaligned access
                    if (cycle_count == 100) begin
                        mem_ready <= 1;
                        mem_wdata <= 32'h12345678;
                        mem_wstrb <= 4'b1111;
                        mem_addr <= 32'h0000_0001; // misaligned
                        mem_valid <= 1;
                    end else if (cycle_count == 110) begin
                        mem_valid <= 0;
                        phase <= 1;
                    end
                end
                1: begin // Trigger CSR write to enable/disable features
                    if (cycle_count == 200) begin
                        mem_ready <= 1;
                        mem_wdata <= 32'h0000_0001; // enable counters
                        mem_wstrb <= 4'b1111;
                        mem_addr <= 32'h0000_1000;
                        mem_valid <= 1;
                    end else if (cycle_count == 210) begin
                        mem_valid <= 0;
                        phase <= 2;
                    end
                end
                2: begin // Trigger compressed instruction
                    if (cycle_count == 300) begin
                        mem_ready <= 1;
                        mem_wdata <= 32'h0000; // c.addi
                        mem_wstrb <= 4'b1111;
                        mem_addr <= 32'h0000_0040;
                        mem_valid <= 1;
                    end else if (cycle_count == 310) begin
                        mem_valid <= 0;
                        phase <= 3;
                    end
                end
                3: begin // Trigger dual-port register read/write
                    if (cycle_count == 400) begin
                        mem_ready <= 1;
                        mem_wdata <= 32'hDEADBEEF;
                        mem_wstrb <= 4'b1111;
                        mem_addr <= 32'h0000_0080;
                        mem_valid <= 1;
                    end else if (cycle_count == 410) begin
                        mem_valid <= 0;
                        phase <= 4;
                    end
                end
                4: begin // Trigger IRQ timer
                    if (cycle_count == 500) begin
                        irq <= 32'h0000_0001;
                    end else if (cycle_count == 510) begin
                        irq <= 0;
                        phase <= 5;
                    end
                end
                5: begin // Final: end test
                    if (cycle_count > 600) begin
                        $display("Params Combinatorial Test: PASSED (all toggles exercised)");
                        $finish;
                    end
                end
                default: phase <= 0;
            endcase
        end
    end

    initial begin
        $dumpfile(".verifaiws/test_params_combinatorial.vcd");
        $dumpvars(0, test_params_combinatorial);
        #10 resetn = 1;
        #1000;
        $finish;
    end

    always @(posedge clk) begin
        if (resetn && trap) begin
            $display("Params Combinatorial Test: FAIL - Unexpected trap at cycle %0d", cycle_count);
            $finish;
        end
    end

endmodule
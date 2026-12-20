// Test runner for PicoRV32 coverage tests
// This testbench runs all coverage tests and reports results

`timescale 1 ns / 1 ps

module test_runner(
    input clk
);
    reg resetn = 0;
    reg [31:0] test_count = 0;
    reg [31:0] pass_count = 0;
    reg [31:0] fail_count = 0;
    reg [31:0] cycle_count = 0;
    
    // Memory-mapped test control
    wire mem_valid;
    wire mem_instr;
    wire mem_ready;
    wire [31:0] mem_addr;
    wire [31:0] mem_wdata;
    wire [3:0] mem_wstrb;
    reg [31:0] mem_rdata;
    
    // IRQ
    reg [31:0] irq = 0;
    wire [31:0] eoi;
    
    // Trap
    wire trap;
    
    // Trace
    wire trace_valid;
    wire [35:0] trace_data;
    
    // Test memory - 64KB
    reg [31:0] memory [0:16383];
    
    // Clock generation - for Verilator, driven from C++
    // always @(posedge clk) clk <= ~clk;
    
    initial begin
        // Load test program - use ultimate coverage test
        // Path is relative to obj_dir where simulation runs
        $readmemh("../../../tests/coverage_ultimate.hex", memory);
    end
    
    // Main control loop
    always @(posedge clk) begin
        cycle_count <= cycle_count + 1;
        
        // Release reset after 10 cycles
        if (cycle_count == 10)
            resetn <= 1;
        
        // Finish after 10000 cycles
        if (cycle_count >= 10000) begin
            $display("\n========================================");
            $display("PicoRV32 Coverage Test Results");
            $display("========================================");
            $display("Tests Run:    %0d", test_count);
            $display("Tests Passed: %0d", pass_count);
            $display("Tests Failed: %0d", fail_count);
            $display("Cycles:       %0d", cycle_count);
            $display("========================================\n");
            
            if (fail_count == 0 && test_count > 0)
                $display("ALL TESTS PASSED");
            else if (test_count == 0)
                $display("NO TESTS RUN");
            else
                $display("SOME TESTS FAILED");
            
            $finish;
        end
    end
    
    // Memory interface
    reg mem_ready_reg;
    assign mem_ready = mem_ready_reg;
    
    always @(posedge clk) begin
        mem_ready_reg <= 0;
        
        if (mem_valid && !mem_ready) begin
            mem_ready_reg <= 1;
            
            // Handle write
            if (|mem_wstrb) begin
                if (mem_wstrb[0]) memory[mem_addr[15:2]][7:0]   <= mem_wdata[7:0];
                if (mem_wstrb[1]) memory[mem_addr[15:2]][15:8]  <= mem_wdata[15:8];
                if (mem_wstrb[2]) memory[mem_addr[15:2]][23:16] <= mem_wdata[23:16];
                if (mem_wstrb[3]) memory[mem_addr[15:2]][31:24] <= mem_wdata[31:24];
                
                // Test result reporting at special address
                if (mem_addr == 32'hFFFF_0000) begin
                    test_count <= test_count + 1;
                    if (mem_wdata == 32'h00000001) begin
                        pass_count <= pass_count + 1;
                        $display("[PASS] Test %0d", test_count);
                    end else begin
                        fail_count <= fail_count + 1;
                        $display("[FAIL] Test %0d - Code: 0x%08x", test_count, mem_wdata);
                    end
                end
            end
            
            // Handle read
            mem_rdata <= memory[mem_addr[15:2]];
        end
    end
    
    // Trace output
    always @(posedge clk) begin
        if (trace_valid)
            $display("TRACE: %09x", trace_data);
    end
    
    // DUT instantiation
    picorv32 #(
        .ENABLE_COUNTERS(1),
        .ENABLE_COUNTERS64(1),
        .ENABLE_REGS_16_31(1),
        .ENABLE_REGS_DUALPORT(1),
        .LATCHED_MEM_RDATA(0),
        .TWO_STAGE_SHIFT(1),
        .BARREL_SHIFTER(0),
        .TWO_CYCLE_COMPARE(0),
        .TWO_CYCLE_ALU(0),
        .COMPRESSED_ISA(1),
        .CATCH_MISALIGN(1),
        .CATCH_ILLINSN(1),
        .ENABLE_PCPI(1),
        .ENABLE_MUL(1),
        .ENABLE_FAST_MUL(0),
        .ENABLE_DIV(1),
        .ENABLE_IRQ(1),
        .ENABLE_IRQ_QREGS(1),
        .ENABLE_IRQ_TIMER(1),
        .ENABLE_TRACE(1),
        .REGS_INIT_ZERO(0),
        .MASKED_IRQ(32'h00000000),
        .LATCHED_IRQ(32'hFFFFFFFF),
        .PROGADDR_RESET(32'h00000000),
        .PROGADDR_IRQ(32'h00000010),
        .STACKADDR(32'h00004000)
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
        .mem_la_read(),
        .mem_la_write(),
        .mem_la_addr(),
        .mem_la_wdata(),
        .mem_la_wstrb(),
        .pcpi_valid(),
        .pcpi_insn(),
        .pcpi_rs1(),
        .pcpi_rs2(),
        .pcpi_wr(1'b0),
        .pcpi_rd(32'h0),
        .pcpi_wait(1'b0),
        .pcpi_ready(1'b0),
        .irq(irq),
        .eoi(eoi),
        .trap(trap),
        .trace_valid(trace_valid),
        .trace_data(trace_data)
    );
    
endmodule

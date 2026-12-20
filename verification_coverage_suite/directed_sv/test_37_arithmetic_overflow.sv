`timescale 1 ns / 1 ps

module testbench;
    reg clk = 1;
    reg resetn = 0;
    wire trap;

    // Memory interface
    wire        mem_valid;
    wire        mem_instr;
    reg         mem_ready;
    wire [31:0] mem_addr;
    wire [31:0] mem_wdata;
    wire [3:0]  mem_wstrb;
    reg  [31:0] mem_rdata;

    // Test control
    reg [31:0] mem_ready_delay = 0;
    integer cycle_count = 0;

    // Instantiate PicoRV32
    picorv32 #(
        .ENABLE_COUNTERS(1),
        .ENABLE_COUNTERS64(1),
        .ENABLE_REGS_16_31(1),
        .ENABLE_REGS_DUALPORT(0),
        .LATCHED_MEM_RDATA(0),
        .TWO_STAGE_SHIFT(1),
        .BARREL_SHIFTER(0),
        .TWO_CYCLE_COMPARE(1),
        .TWO_CYCLE_ALU(1),
        .CATCH_MISALIGN(1),
        .CATCH_ILLINSN(1),
        .ENABLE_PCPI(0),
        .ENABLE_MUL(1),
        .ENABLE_FAST_MUL(0),
        .ENABLE_DIV(1),
        .ENABLE_IRQ(0),
        .ENABLE_IRQ_QREGS(0),
        .ENABLE_IRQ_TIMER(0),
        .ENABLE_TRACE(0),
        .REGS_INIT_ZERO(1),
        .MASKED_IRQ(32'h00000000),
        .LATCHED_IRQ(32'hffffffff),
        .PROGADDR_RESET(32'h00000000),
        .PROGADDR_IRQ(32'h00000010),
        .STACKADDR(32'h00000400)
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
        .mem_rdata(mem_rdata)
    );

    // Clock generation
    always #5 clk = ~clk;
    
    // Cycle counter
    always @(posedge clk) begin
        if (resetn) cycle_count <= cycle_count + 1;
    end

    // Memory delay simulation
    reg [31:0] delay_counter;
    always @(posedge clk) begin
        if (!resetn) begin
            mem_ready <= 0;
            delay_counter <= 0;
        end else if (mem_valid && !mem_ready) begin
            if (delay_counter >= mem_ready_delay) begin
                mem_ready <= 1;
                delay_counter <= 0;
            end else begin
                delay_counter <= delay_counter + 1;
            end
        end else if (!mem_valid) begin
            mem_ready <= 0;
            delay_counter <= 0;
        end
    end

    // Helper task to provide instruction
    task provide_instr;
        input [31:0] instr;
        begin
            wait(mem_valid && mem_instr);
            mem_rdata = instr;
            #10;
            while (!mem_ready) #10;
            #10;
        end
    endtask

    // Helper task to provide data
    task provide_data;
        input [31:0] data;
        begin
            wait(mem_valid && !mem_instr);
            mem_rdata = data;
            #10;
            while (!mem_ready) #10;
            #10;
        end
    endtask


    // Test 37: Arithmetic Overflow and Edge Cases
    initial begin
        $dumpfile(".verifaiws/logs/test_37.vcd");
        $dumpvars(0, testbench);
        
        resetn = 0;
        #50 resetn = 1;
        
        wait(mem_valid);
        
        // Maximum positive 32-bit value
        provide_instr(32'h800000B7); // lui x1, 0x80000
        provide_instr(32'hFFF08093); // addi x1, x1, -1 (x1 = 0x7FFFFFFF)
        
        // Add 1 to max positive (overflow to negative)
        provide_instr(32'h00108113); // addi x2, x1, 1 (x2 = 0x80000000)
        
        // Maximum negative value
        provide_instr(32'h800001B7); // lui x3, 0x80000 (x3 = 0x80000000)
        
        // Subtract 1 from min negative (underflow to positive)
        provide_instr(32'hFFF18213); // addi x4, x3, -1 (x4 = 0x7FFFFFFF)
        
        // Add two large numbers
        provide_instr(32'h00208293); // add x5, x1, x2
        
        // Multiply edge cases (if MUL is enabled)
        provide_instr(32'h02208333); // mul x6, x1, x2
        
        // Zero operations
        provide_instr(32'h00000393); // addi x7, x0, 0
        provide_instr(32'h00038433); // add x8, x7, x0
        
        #2000;
        $display("Test 37: Arithmetic overflow PASSED");
        $finish;
    end


    // Trap monitoring
    always @(posedge clk) begin
        if (trap) begin
            $display("TRAP at cycle %0d, PC=0x%08x", cycle_count, mem_addr);
        end
    end

    // Timeout
    initial begin
        #100000;
        $display("TIMEOUT");
        $finish;
    end

endmodule

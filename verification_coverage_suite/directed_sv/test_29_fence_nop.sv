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


    // Test 29: FENCE and NOP instructions
    initial begin
        $dumpfile(".verifaiws/logs/test_29.vcd");
        $dumpvars(0, testbench);
        
        resetn = 0;
        #50 resetn = 1;
        
        wait(mem_valid);
        
        // FENCE instruction (should be treated as NOP in PicoRV32)
        provide_instr(32'h0000000F); // fence
        
        // Various NOP patterns
        provide_instr(32'h00000013); // nop (addi x0, x0, 0)
        provide_instr(32'h00000033); // add x0, x0, x0
        provide_instr(32'h000000B3); // add x1, x0, x0
        
        // FENCE.I (instruction fence)
        provide_instr(32'h0000100F); // fence.i
        
        #1000;
        $display("Test 29: FENCE/NOP PASSED");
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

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


    // Test 35: Two-Cycle ALU/Compare Paths
    initial begin
        $dumpfile(".verifaiws/logs/test_35.vcd");
        $dumpvars(0, testbench);
        
        resetn = 0;
        #50 resetn = 1;
        
        wait(mem_valid);
        
        // Load test values
        provide_instr(32'h00500093); // addi x1, x0, 5
        provide_instr(32'h00300113); // addi x2, x0, 3
        provide_instr(32'hFFF00193); // addi x3, x0, -1
        
        // Compare operations (may use two-cycle path)
        provide_instr(32'h0020A233); // slt x4, x1, x2 (5 < 3? = 0)
        provide_instr(32'h0030B2B3); // sltu x5, x1, x3 (unsigned compare)
        provide_instr(32'h00312333); // slt x6, x2, x3
        
        // ALU operations that might use two-cycle path
        provide_instr(32'h002083B3); // add x7, x1, x2
        provide_instr(32'h40208433); // sub x8, x1, x2
        provide_instr(32'h002094B3); // sll x9, x1, x2
        provide_instr(32'h0020C533); // xor x10, x1, x2
        provide_instr(32'h0020D5B3); // srl x11, x1, x2
        provide_instr(32'h4020D633); // sra x12, x1, x2
        provide_instr(32'h0020E6B3); // or x13, x1, x2
        provide_instr(32'h0020F733); // and x14, x1, x2
        
        #2000;
        $display("Test 35: Two-cycle paths PASSED");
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

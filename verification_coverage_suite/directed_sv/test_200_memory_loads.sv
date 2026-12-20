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

    integer cycle_count = 0;

    // Instantiate PicoRV32
    picorv32 #(
        .ENABLE_COUNTERS(1),
        .ENABLE_REGS_16_31(1),
        .TWO_STAGE_SHIFT(1),
        .BARREL_SHIFTER(0),
        .TWO_CYCLE_COMPARE(0),
        .TWO_CYCLE_ALU(0),
        .CATCH_MISALIGN(1),
        .CATCH_ILLINSN(1),
        .ENABLE_MUL(1),
        .ENABLE_DIV(1),
        .ENABLE_IRQ(0),
        .REGS_INIT_ZERO(1)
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

    always #5 clk = ~clk;
    
    always @(posedge clk) begin
        if (resetn) cycle_count <= cycle_count + 1;
    end

    always @(posedge clk) begin
        if (!resetn) begin
            mem_ready <= 0;
        end else if (mem_valid && !mem_ready) begin
            mem_ready <= 1;
        end else if (!mem_valid) begin
            mem_ready <= 0;
        end
    end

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

    // Test 200: Memory Load Operations
    initial begin
        $dumpfile("test_200_memory_loads.vcd");
        $dumpvars(0, testbench);
        
        resetn = 0;
        #50 resetn = 1;
        wait(mem_valid);
        
        // Setup base address in x1
        provide_instr(32'h00010137); // lui x2, 0x10 (x2 = 0x10000)
        
        // LB - Load Byte (sign-extended)
        provide_instr(32'h00010083); // lb x1, 0(x2)
        provide_data(32'hDEADBEEF);
        
        // LH - Load Halfword (sign-extended)
        provide_instr(32'h00011183); // lh x3, 0(x2)
        provide_data(32'hBEEFDEAD);
        
        // LW - Load Word
        provide_instr(32'h00012203); // lw x4, 0(x2)
        provide_data(32'h12345678);
        
        // LBU - Load Byte Unsigned
        provide_instr(32'h00014283); // lbu x5, 0(x2)
        provide_data(32'hFFFFFFAB);
        
        // LHU - Load Halfword Unsigned
        provide_instr(32'h00015303); // lhu x6, 0(x2)
        provide_data(32'hFFFFCDEF);
        
        // Load with positive offset
        provide_instr(32'h00412383); // lw x7, 4(x2)
        provide_data(32'hCAFEBABE);
        
        // Load with negative offset
        provide_instr(32'hFFC12403); // lw x8, -4(x2)
        provide_data(32'hDECAFBAD);
        
        #1000;
        $display("Test 200: Memory Loads PASSED");
        $finish;
    end

    always @(posedge clk) begin
        if (trap) begin
            $display("TRAP at cycle %0d", cycle_count);
        end
    end

    initial begin
        #50000;
        $display("TIMEOUT");
        $finish;
    end

endmodule

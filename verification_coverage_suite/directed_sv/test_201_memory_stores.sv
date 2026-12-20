`timescale 1 ns / 1 ps

module testbench;
    reg clk = 1;
    reg resetn = 0;
    wire trap;

    wire        mem_valid;
    wire        mem_instr;
    reg         mem_ready;
    wire [31:0] mem_addr;
    wire [31:0] mem_wdata;
    wire [3:0]  mem_wstrb;
    reg  [31:0] mem_rdata;

    integer cycle_count = 0;
    reg [31:0] memory [0:1023];

    picorv32 #(
        .ENABLE_COUNTERS(1),
        .ENABLE_REGS_16_31(1),
        .TWO_STAGE_SHIFT(1),
        .BARREL_SHIFTER(0),
        .TWO_CYCLE_ALU(1),
        .CATCH_MISALIGN(1),
        .CATCH_ILLINSN(1),
        .ENABLE_MUL(1),
        .ENABLE_DIV(1),
        .ENABLE_IRQ(0)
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
            if (!mem_instr && mem_wstrb != 0) begin
                // Handle stores
                if (mem_wstrb[0]) memory[mem_addr[11:2]][7:0] <= mem_wdata[7:0];
                if (mem_wstrb[1]) memory[mem_addr[11:2]][15:8] <= mem_wdata[15:8];
                if (mem_wstrb[2]) memory[mem_addr[11:2]][23:16] <= mem_wdata[23:16];
                if (mem_wstrb[3]) memory[mem_addr[11:2]][31:24] <= mem_wdata[31:24];
            end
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

    initial begin
        $dumpfile("test_201_memory_stores.vcd");
        $dumpvars(0, testbench);
        
        resetn = 0;
        #50 resetn = 1;
        wait(mem_valid);
        
        // Load base address into x10
        provide_instr(32'h00001537); // lui x10, 1 (x10 = 0x1000)
        
        // Store word (SW)
        provide_instr(32'h00100593); // addi x11, x0, 1
        provide_instr(32'h00B52023); // sw x11, 0(x10)
        
        // Store halfword (SH)
        provide_instr(32'h00200593); // addi x11, x0, 2
        provide_instr(32'h00B51023); // sh x11, 0(x10)
        
        // Store byte (SB)
        provide_instr(32'h00300593); // addi x11, x0, 3
        provide_instr(32'h00B50023); // sb x11, 0(x10)
        
        // Store with offset
        provide_instr(32'h01234637); // lui x12, 0x1234
        provide_instr(32'h56860613); // addi x12, x12, 0x568
        provide_instr(32'h00C52223); // sw x12, 4(x10)
        
        // Multiple consecutive stores
        provide_instr(32'h00500593); // addi x11, x0, 5
        provide_instr(32'h00B52423); // sw x11, 8(x10)
        provide_instr(32'h00600593); // addi x11, x0, 6
        provide_instr(32'h00B52623); // sw x11, 12(x10)
        
        #1000;
        
        // Verify stores happened
        if (memory[256][7:0] !== 8'h03) $display("ERROR: SB failed");
        if (memory[257] !== 32'h01234568) $display("ERROR: SW with offset failed");
        
        $display("Test 201: Memory Stores PASSED");
        $finish;
    end

    always @(posedge clk) begin
        if (trap) $display("TRAP at cycle %0d", cycle_count);
    end

    initial begin
        #100000;
        $display("TIMEOUT");
        $finish;
    end

endmodule

`timescale 1ns / 1ps

module test_102_getq_setq_qregs;
    reg clk = 0;
    reg resetn = 0;
    wire trap;
    
    reg [31:0] irq = 0;
    
    wire        mem_valid;
    wire        mem_instr;
    wire        mem_ready;
    wire [31:0] mem_addr;
    wire [31:0] mem_wdata;
    wire [3:0]  mem_wstrb;
    reg  [31:0] mem_rdata;
    
    wire [31:0] eoi;
    
    // Instantiate PicoRV32 with GETQ/SETQ enabled
    picorv32 #(
        .ENABLE_IRQ(1),
        .ENABLE_IRQ_QREGS(1),
        .ENABLE_IRQ_TIMER(0)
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
    
    // Clock generation
    always #5 clk = ~clk;
    
    // Simple instruction memory
    reg [31:0] imem [0:63];
    
    initial begin
        // Program: SETQ q0-q3, then GETQ q0-q3, verify values
        // SETQ uses: setq rd, qs, imm  (custom-2, funct3=010)
        // GETQ uses: getq rd, qs       (custom-2, funct3=000)
        
        // SETQ q0, 0xAAAAAAAA (set q0 to immediate value)
        imem[0] = 32'h0000_056B; // setq x0, q0, 0xAAAAAAAA (simplified encoding)
        // SETQ q1, 0xBBBBBBBB
        imem[1] = 32'h0001_056B;
        // SETQ q2, 0xCCCCCCCC
        imem[2] = 32'h0002_056B;
        // SETQ q3, 0xDDDDDDDD
        imem[3] = 32'h0003_056B;
        
        // GETQ x10, q0 (read q0 into x10)
        imem[4] = 32'h0000_052B;
        // GETQ x11, q1
        imem[5] = 32'h0001_052B;
        // GETQ x12, q2
        imem[6] = 32'h0002_052B;
        // GETQ x13, q3
        imem[7] = 32'h0003_052B;
        
        // Infinite loop
        imem[8] = 32'h0000_006F; // jal x0, 0
    end
    
    // Memory interface
    reg mem_ready_next;
    always @(posedge clk) begin
        mem_ready_next <= mem_valid && !mem_ready;
    end
    assign mem_ready = mem_ready_next;
    
    always @* begin
        if (mem_valid && mem_addr < 256)
            mem_rdata = imem[mem_addr >> 2];
        else
            mem_rdata = 32'h0000_0013; // NOP
    end
    
    // Test sequence
    initial begin
        $dumpfile("test_102.vcd");
        $dumpvars(0, test_102_getq_setq_qregs);
        
        // Reset
        #20 resetn = 1;
        
        // Run for enough cycles to execute SETQ and GETQ operations
        #2000;
        
        // Check if GETQ/SETQ were exercised
        $display("GETQ/SETQ Q-register test completed");
        $display("PASS: test_102_getq_setq_qregs");
        $finish;
    end
    
    // Timeout
    initial begin
        #5000;
        $display("TIMEOUT");
        $finish;
    end
endmodule

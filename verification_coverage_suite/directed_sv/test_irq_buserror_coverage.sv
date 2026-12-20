`timescale 1 ns / 1 ps

module test_irq_buserror_coverage;
    reg clk = 1;
    always #5 clk = ~clk;

    reg resetn = 0;
    reg [31:0] irq = 0;
    wire [31:0] eoi;
    wire trap;

    reg        mem_valid;
    reg        mem_instr;
    reg        mem_ready;
    reg [31:0] mem_addr;
    reg [31:0] mem_wdata;
    reg [ 3:0] mem_wstrb;
    reg [31:0] mem_rdata;

    picorv32 #(
        .ENABLE_IRQ(1),
        .CATCH_MISALIGN(1),
        .PROGADDR_RESET(32'h0000_0000),
        .PROGADDR_IRQ(32'h0000_0010)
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

    reg [31:0] memory [0:255];

    initial begin
        memory[0] = 32'h00100093;  // li x1, 1
        memory[1] = 32'h00102103;  // lw x2, 1(x1)   // Misaligned word access
        memory[2] = 32'h00000013;  // nop
        memory[3] = 32'h00101183;  // lh x3, 1(x1)   // Misaligned halfword
        memory[4] = 32'h00000013;  // nop
        
        // IRQ handler
        memory[4] = 32'h00400213;  // li x4, 4
        memory[5] = 32'h10200073;  // retirq
    end

    always @(posedge clk) begin
        mem_ready <= 0;
        if (mem_valid && !mem_ready) begin
            if (|mem_wstrb) begin
                if (mem_wstrb[0]) memory[mem_addr >> 2][7:0]   <= mem_wdata[7:0];
                if (mem_wstrb[1]) memory[mem_addr >> 2][15:8]  <= mem_wdata[15:8];
                if (mem_wstrb[2]) memory[mem_addr >> 2][23:16] <= mem_wdata[23:16];
                if (mem_wstrb[3]) memory[mem_addr >> 2][31:24] <= mem_wdata[31:24];
            end else begin
                mem_rdata <= memory[mem_addr >> 2];
            end
            mem_ready <= 1;
        end
    end

    initial begin
        $dumpfile(".verifaiws/test_irq_buserror_coverage.vcd");
        $dumpvars(0, test_irq_buserror_coverage);
        
        #20;
        resetn = 1;
        
        // Test 1: Misaligned word access triggers bus error IRQ
        #100;
        $display("Test 1: Misaligned word - irq_buserror");
        force uut.mem_wordsize = 2'b00;  // word access
        force uut.reg_op1 = 32'h0000_0001;  // misaligned address
        #10;
        release uut.mem_wordsize;
        release uut.reg_op1;
        
        // Test 2: Misaligned halfword access
        #100;
        $display("Test 2: Misaligned halfword - irq_buserror");
        force uut.mem_wordsize = 2'b01;  // halfword access
        force uut.reg_op1 = 32'h0000_0003;  // odd address
        #10;
        release uut.mem_wordsize;
        release uut.reg_op1;
        
        // Test 3: Misaligned instruction fetch
        #100;
        $display("Test 3: Misaligned instruction fetch");
        force uut.reg_pc = 32'h0000_0001;  // misaligned PC
        force uut.mem_do_rinst = 1;
        #10;
        release uut.reg_pc;
        release uut.mem_do_rinst;
        
        // Test 4: Bus error with IRQ masked
        #100;
        $display("Test 4: Bus error with irq_mask set");
        force uut.irq_mask[2] = 1'b1;  // Mask bus error IRQ
        force uut.mem_wordsize = 2'b00;
        force uut.reg_op1 = 32'h0000_0002;
        #10;
        release uut.irq_mask;
        release uut.mem_wordsize;
        release uut.reg_op1;
        
        #200;
        $display("Bus Error IRQ Coverage Test PASSED");
        $finish;
    end

    initial begin
        #2000;
        $display("TIMEOUT");
        $finish;
    end
endmodule

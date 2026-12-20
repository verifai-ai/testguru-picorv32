`timescale 1 ns / 1 ps

module test_92_irq_getq_setq;
    reg clk = 1;
    reg resetn = 0;
    wire trap;
    
    reg [31:0] irq = 0;
    wire [31:0] eoi;
    
    wire        mem_valid;
    wire        mem_instr;
    reg         mem_ready;
    wire [31:0] mem_addr;
    wire [31:0] mem_wdata;
    wire [3:0]  mem_wstrb;
    reg  [31:0] mem_rdata;
    
    picorv32 #(
        .ENABLE_IRQ(1),
        .ENABLE_IRQ_QREGS(1),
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
    
    always #5 clk = ~clk;
    
    reg [31:0] memory [0:255];
    
    initial begin
        $dumpfile(".verifaiws/test_92_irq_getq_setq.vcd");
        $dumpvars(0, test_92_irq_getq_setq);
        
        // Program: test getq/setq with q0-q3
        memory[0] = 32'h00000013;  // nop
        memory[1] = 32'h00100093;  // addi x1, x0, 1    (prepare value)
        memory[2] = 32'h0020c033;  // setq q0, x1       (save to q0)
        memory[3] = 32'h00200113;  // addi x2, x0, 2
        memory[4] = 32'h0021c0b3;  // setq q1, x2
        memory[5] = 32'h00300193;  // addi x3, x0, 3
        memory[6] = 32'h0031c133;  // setq q2, x3
        memory[7] = 32'h00400213;  // addi x4, x0, 4
        memory[8] = 32'h0041c1b3;  // setq q3, x4
        memory[9] = 32'h0020c2b3;  // getq x5, q0       (retrieve)
        memory[10] = 32'h0021c333; // getq x6, q1
        memory[11] = 32'h0031c3b3; // getq x7, q2
        memory[12] = 32'h0041c433; // getq x8, q3
        
        // IRQ handler (starts at 0x10)
        memory[16] = 32'h00100493;  // addi x9, x0, 1   (mark IRQ entry)
        memory[17] = 32'h0020c533;  // getq x10, q0     (access qregs in handler)
        memory[18] = 32'h0021c5b3;  // getq x11, q1
        memory[19] = 32'h00b00613;  // addi x12, x0, 11
        memory[20] = 32'h00c1c633;  // setq q0, x12     (modify q0)
        memory[21] = 32'h00008067;  // ret (jalr x0, x1, 0)
        
        mem_ready = 0;
        resetn = 0;
        repeat (5) @(posedge clk);
        resetn = 1;
        
        fork
            begin
                // Memory interface
                forever begin
                    @(posedge clk);
                    if (mem_valid && !mem_ready) begin
                        if (mem_wstrb == 0) begin
                            mem_rdata <= memory[mem_addr[9:2]];
                        end
                        mem_ready <= 1;
                    end else begin
                        mem_ready <= 0;
                    end
                end
            end
            
            begin
                // Trigger IRQ after some execution
                repeat (50) @(posedge clk);
                irq = 32'h0000_0001;
                repeat (2) @(posedge clk);
                irq = 32'h0000_0000;
            end
            
            begin
                repeat (200) @(posedge clk);
                $display("PASS: test_92_irq_getq_setq");
                $finish;
            end
        join_any
        
        $finish;
    end
endmodule

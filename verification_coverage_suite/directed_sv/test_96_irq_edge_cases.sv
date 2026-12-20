`timescale 1 ns / 1 ps

module test_96_irq_edge_cases;
    reg clk = 1;
    reg resetn = 0;
    wire trap;

    always #5 clk = ~clk;

    wire        mem_valid;
    wire        mem_instr;
    reg         mem_ready;
    wire [31:0] mem_addr;
    wire [31:0] mem_wdata;
    wire [3:0]  mem_wstrb;
    reg  [31:0] mem_rdata;

    wire [31:0] irq;
    reg  [31:0] irq_reg = 0;
    assign irq = irq_reg;

    picorv32 #(
        .ENABLE_IRQ(1),
        .ENABLE_IRQ_QREGS(1),
        .ENABLE_IRQ_TIMER(1),
        .LATCHED_IRQ(32'hFFFFFFFF)
    ) uut (
        .clk         (clk        ),
        .resetn      (resetn     ),
        .trap        (trap       ),
        .mem_valid   (mem_valid  ),
        .mem_instr   (mem_instr  ),
        .mem_ready   (mem_ready  ),
        .mem_addr    (mem_addr   ),
        .mem_wdata   (mem_wdata  ),
        .mem_wstrb   (mem_wstrb  ),
        .mem_rdata   (mem_rdata  ),
        .irq         (irq        ),
        .eoi         (           )
    );

    reg [31:0] memory [0:4095];

    initial begin
        // Program: test edge cases
        // 1. IRQ arrives during multi-cycle instruction
        // 2. Multiple IRQs arrive simultaneously  
        // 3. IRQ mask changes while IRQ pending
        // 4. Timer wraps around
        
        memory[0] = 32'h00000013;  // nop
        memory[1] = 32'h00100093;  // addi x1, x0, 1
        memory[2] = 32'h00200113;  // addi x2, x0, 2
        
        // Multi-cycle load/store
        memory[3] = 32'h0000A183;  // lw x3, 0(x1)  // IRQ will arrive here
        memory[4] = 32'h00302023;  // sw x3, 0(x0)
        
        // Enable IRQ with mask
        memory[5] = 32'h00700093;  // addi x1, x0, 7  // mask = 0x7
        memory[6] = 32'h0640B073;  // csrw mie, x1
        memory[7] = 32'h00800093;  // addi x1, x0, 8  // enable global IRQ
        memory[8] = 32'h3000B073;  // csrw mstatus, x1
        
        // Change mask dynamically
        memory[9] = 32'h00300093;  // addi x1, x0, 3  // new mask
        memory[10] = 32'h0640B073; // csrw mie, x1
        
        // Timer operations
        memory[11] = 32'hFFFFE0B7; // lui x1, 0xFFFFE  // large timer value
        memory[12] = 32'hFFF08093; // addi x1, x1, -1  // x1 = 0xFFFFFFF
        memory[13] = 32'h0680B073; // csrw mtimel, x1
        
        memory[14] = 32'h00100093; // addi x1, x0, 1
        memory[15] = 32'h0690B073; // csrw mtimeh, x1  // high word = 1
        
        // Wait loop (timer will wrap)
        memory[16] = 32'h00000013; // nop
        memory[17] = 32'h00000013; // nop
        memory[18] = 32'h00000013; // nop
        memory[19] = 32'h00000013; // nop
        memory[20] = 32'h00000013; // nop
        
        // End
        memory[21] = 32'h00100073; // ebreak
    end

    integer cycle_count = 0;
    
    always @(posedge clk) begin
        mem_ready <= 0;
        cycle_count <= cycle_count + 1;
        
        if (mem_valid && !mem_ready) begin
            mem_ready <= 1;
            if (mem_wstrb) begin
                // Write
                if (mem_wstrb[0]) memory[mem_addr[13:2]][7:0]   <= mem_wdata[7:0];
                if (mem_wstrb[1]) memory[mem_addr[13:2]][15:8]  <= mem_wdata[15:8];
                if (mem_wstrb[2]) memory[mem_addr[13:2]][23:16] <= mem_wdata[23:16];
                if (mem_wstrb[3]) memory[mem_addr[13:2]][31:24] <= mem_wdata[31:24];
            end else begin
                // Read
                mem_rdata <= memory[mem_addr[13:2]];
            end
        end
        
        // Edge case 1: IRQ during multi-cycle instruction (cycle 15-20)
        if (cycle_count == 17) begin
            irq_reg <= 32'h00000001;  // IRQ channel 0
            $display("[%0t] Edge case 1: IRQ during multi-cycle instruction", $time);
        end
        
        // Edge case 2: Multiple simultaneous IRQs (cycle 40-45)
        if (cycle_count == 42) begin
            irq_reg <= 32'h00000007;  // IRQs on channels 0,1,2
            $display("[%0t] Edge case 2: Multiple simultaneous IRQs", $time);
        end
        
        // Edge case 3: IRQ mask change while IRQ pending (cycle 60-65)
        if (cycle_count == 62) begin
            irq_reg <= 32'h00000006;  // IRQs on channels 1,2
            $display("[%0t] Edge case 3: Mask change with pending IRQ", $time);
        end
        
        // Clear IRQs after some cycles
        if (cycle_count == 70) begin
            irq_reg <= 32'h00000000;
        end
    end

    initial begin
        $dumpfile("test_96_irq_edge_cases.vcd");
        $dumpvars(0, test_96_irq_edge_cases);
        
        repeat (10) @(posedge clk);
        resetn <= 1;
        
        // Run until ebreak or timeout
        repeat (1000) @(posedge clk);
        
        $display("Test completed: IRQ edge cases");
        $finish;
    end
endmodule

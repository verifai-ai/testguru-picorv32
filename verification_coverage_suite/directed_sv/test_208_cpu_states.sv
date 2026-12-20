`timescale 1 ns / 1 ps

module test_208_cpu_states (
    input clk,
    output reg [31:0] instr,
    output reg [31:0] data,
    output reg        ready,
    input      [31:0] mem_addr,
    input             mem_valid,
    input             mem_instr,
    input      [3:0]  mem_wstrb,
    input      [31:0] mem_wdata,
    input             trap
);
    // CPU State Machine Test
    // Tests various CPU states: fetch, decode, execute, memory, writeback
    // Also tests pipeline stalls, dependencies, and state transitions

    reg [31:0] cycle_count = 0;
    reg [31:0] test_phase = 0;

    always @(posedge clk) begin
        cycle_count <= cycle_count + 1;
        ready <= 1'b0;
        
        case (cycle_count)
            // Phase 1: Test basic fetch-decode-execute pipeline
            // Simple sequential instructions
            0: begin
                instr <= 32'h00100093; // ADDI x1, x0, 1
                ready <= 1'b1;
                test_phase <= 1;
            end
            1: begin
                instr <= 32'h00200113; // ADDI x2, x0, 2
                ready <= 1'b1;
            end
            2: begin
                instr <= 32'h002081b3; // ADD x3, x1, x2  (x3 = 3)
                ready <= 1'b1;
            end
            3: begin
                instr <= 32'h00318233; // ADD x4, x3, x3  (x4 = 6)
                ready <= 1'b1;
            end

            // Phase 2: Test memory wait states
            // Load instruction that may stall
            4: begin
                instr <= 32'h01000293; // ADDI x5, x0, 16  (address)
                ready <= 1'b1;
                test_phase <= 2;
            end
            5: begin
                instr <= 32'h0002a303; // LW x6, 0(x5)
                ready <= 1'b1;
            end
            6: begin
                // Provide data for load with delay
                if (mem_valid && !mem_instr) begin
                    data <= 32'hDEADBEEF;
                    ready <= 1'b1;
                end else begin
                    ready <= 1'b0; // Stall
                end
            end
            7: begin
                instr <= 32'h00630393; // ADD x7, x6, x6  (use loaded data)
                ready <= 1'b1;
            end

            // Phase 3: Test store wait states
            8: begin
                instr <= 32'h02000413; // ADDI x8, x0, 32
                ready <= 1'b1;
                test_phase <= 3;
            end
            9: begin
                instr <= 32'h00742023; // SW x7, 0(x8)
                ready <= 1'b1;
            end
            10: begin
                // Acknowledge store
                if (mem_valid && !mem_instr && mem_wstrb != 0) begin
                    ready <= 1'b1;
                end else begin
                    ready <= 1'b0;
                end
            end

            // Phase 4: Test data dependencies and forwarding
            11: begin
                instr <= 32'h00500493; // ADDI x9, x0, 5
                ready <= 1'b1;
                test_phase <= 4;
            end
            12: begin
                instr <= 32'h00148493; // ADDI x9, x9, 1  (x9 = 6)
                ready <= 1'b1;
            end
            13: begin
                instr <= 32'h00148493; // ADDI x9, x9, 1  (x9 = 7)
                ready <= 1'b1;
            end
            14: begin
                instr <= 32'h00948533; // ADD x10, x9, x9  (x10 = 14)
                ready <= 1'b1;
            end

            // Phase 5: Test branch misprediction and pipeline flush
            15: begin
                instr <= 32'h00000593; // ADDI x11, x0, 0
                ready <= 1'b1;
                test_phase <= 5;
            end
            16: begin
                instr <= 32'h00100613; // ADDI x12, x0, 1
                ready <= 1'b1;
            end
            17: begin
                instr <= 32'h00c5c463; // BLT x11, x12, 8  (taken, skip next 2 instrs)
                ready <= 1'b1;
            end
            18: begin
                instr <= 32'hDEADBEEF; // Should be skipped
                ready <= 1'b1;
            end
            19: begin
                instr <= 32'hBADC0DE0; // Should be skipped
                ready <= 1'b1;
            end
            20: begin
                instr <= 32'h00D00693; // ADDI x13, x0, 13  (branch target)
                ready <= 1'b1;
            end

            // Phase 6: Test multiple memory operations
            21: begin
                instr <= 32'h10000713; // ADDI x14, x0, 256
                ready <= 1'b1;
                test_phase <= 6;
            end
            22: begin
                instr <= 32'h00072783; // LW x15, 0(x14)
                ready <= 1'b1;
            end
            23: begin
                if (mem_valid && !mem_instr) begin
                    data <= 32'h12345678;
                    ready <= 1'b1;
                end
            end
            24: begin
                instr <= 32'h00472803; // LW x16, 4(x14)
                ready <= 1'b1;
            end
            25: begin
                if (mem_valid && !mem_instr) begin
                    data <= 32'h9ABCDEF0;
                    ready <= 1'b1;
                end
            end
            26: begin
                instr <= 32'h01078893; // ADDI x17, x15, 16
                ready <= 1'b1;
            end

            // Phase 7: Test state machine reset behavior
            // Jump to reset-like state
            27: begin
                instr <= 32'h000000EF; // JAL x1, 0  (jump to self)
                ready <= 1'b1;
                test_phase <= 7;
            end
            28: begin
                instr <= 32'h00000093; // ADDI x1, x0, 0  (nop-like)
                ready <= 1'b1;
            end

            // End test
            29: begin
                instr <= 32'h00100073; // EBREAK
                ready <= 1'b1;
                test_phase <= 8;
            end

            default: begin
                instr <= 32'h00000013; // NOP
                ready <= 1'b0;
            end
        endcase
    end

    // Monitor state transitions
    always @(posedge clk) begin
        if (mem_valid) begin
            if (mem_instr)
                $display("Cycle %0d: Fetch from addr 0x%h", cycle_count, mem_addr);
            else if (mem_wstrb != 0)
                $display("Cycle %0d: Store to addr 0x%h, data 0x%h, strb %b", 
                         cycle_count, mem_addr, mem_wdata, mem_wstrb);
            else
                $display("Cycle %0d: Load from addr 0x%h", cycle_count, mem_addr);
        end
        
        if (trap)
            $display("Cycle %0d: Trap detected in phase %0d", cycle_count, test_phase);
    end

endmodule

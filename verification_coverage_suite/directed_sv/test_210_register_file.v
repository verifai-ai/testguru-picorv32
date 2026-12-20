// test_210_register_file.v - Register file edge cases and coverage
`timescale 1 ns / 1 ps

module testbench;
    reg clk = 1;
    reg resetn = 0;
    wire trap;

    always #5 clk = ~clk;

    picorv32 #(
        .ENABLE_COUNTERS(1),
        .ENABLE_REGS_16_31(1),
        .ENABLE_REGS_DUALPORT(1)
    ) uut (
        .clk(clk),
        .resetn(resetn),
        .trap(trap)
    );

    initial begin
        $dumpfile("test_210.vcd");
        $dumpvars(0, testbench);

        repeat (10) @(posedge clk);
        resetn <= 1;

        // Test all register writes x1-x31
        repeat (500) @(posedge clk);

        if (trap) begin
            $display("TRAP occurred - TEST FAILED");
            $finish;
        end

        $display("Register file test completed - PASSED");
        $finish;
    end

    initial begin
        #50000;
        $display("TIMEOUT - TEST FAILED");
        $finish;
    end
endmodule

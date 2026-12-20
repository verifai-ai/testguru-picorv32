module DFFHQx4_ASAP7_75t_SL (
    input CLK,
    input D,
    output reg Q
);
    always @(posedge CLK)
        Q <= D;
endmodule

module det_2x2 #(
    parameter INT_SIZE = 8
)(
    input wire [INT_SIZE-1:0] a,
    input wire [INT_SIZE-1:0] b,
    input wire [INT_SIZE-1:0] c,
    input wire [INT_SIZE-1:0] d,
    output wire [2*INT_SIZE-1:0] det
);
    wire [2*INT_SIZE-1:0] p1,p2;
    wire [INT_SIZE-1:0] out_msb,out_lsb;
    wallace_booth_multiplier prod1(.A(a),.B(d),.P(p1));
    wallace_booth_multiplier prod2(.A(b),.B(c),.P(p2));
    kogge_stone_16 adder(.A(p1),.B(p2),.sub_en(1'b1),.Sum_lsb(out_lsb),.Sum_msb(out_msb));
    assign det={out_msb,out_lsb};

endmodule

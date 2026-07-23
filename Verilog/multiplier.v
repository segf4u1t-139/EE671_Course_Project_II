module wallace_booth_multiplier (
    input  signed [ 7:0] A,
    input  signed [ 7:0] B,
    output signed [15:0] P
);
    wire [15:0] pp0, pp1, pp2, pp3;
    wire neg0, neg1, neg2, neg3;

    booth_encoder_radix4 enc0 (
        .A(A),
        .code({B[1], B[0], 1'b0}),
        .PP(pp0),
        .neg(neg0)
    );
    booth_encoder_radix4 enc1 (
        .A(A),
        .code(B[3:1]),
        .PP(pp1),
        .neg(neg1)
    );
    booth_encoder_radix4 enc2 (
        .A(A),
        .code(B[5:3]),
        .PP(pp2),
        .neg(neg2)
    );
    booth_encoder_radix4 enc3 (
        .A(A),
        .code(B[7:5]),
        .PP(pp3),
        .neg(neg3)
    );

    wire [15:0] pp0_s, pp1_s, pp2_s, pp3_s;
    assign pp0_s = pp0;
    assign pp1_s = pp1 << 2;
    assign pp2_s = pp2 << 4;
    assign pp3_s = pp3 << 6;

    wire [15:0] neg_correction;
    assign neg_correction = {9'b0, neg3, 1'b0, neg2, 1'b0, neg1, 1'b0, neg0};

    wire [15:0] sum_L1, carry_L1;
    wire [15:0] sum_L2, carry_L2;
    wire [15:0] sum_L3, carry_L3;

    carry_save_adder csa1 (
        .x(pp0_s),
        .y(pp1_s),
        .z(pp2_s),
        .s(sum_L1),
        .c(carry_L1)
    );

    carry_save_adder csa2 (
        .x(sum_L1),
        .y({carry_L1[14:0], 1'b0}),
        .z(pp3_s),
        .s(sum_L2),
        .c(carry_L2)
    );
    carry_save_adder csa3 (
        .x(sum_L2),
        .y({carry_L2[14:0], 1'b0}),
        .z(neg_correction),
        .s(sum_L3),
        .c(carry_L3)
    );

    kogge_stone_16 adder_for_multiplier (
        .A(sum_L3),
        .B({carry_L3[14:0], 1'b0}),
        .sub_en(1'b0),
        .Sum_lsb(P[7:0]),
        .Sum_msb(P[15:8])
    );

endmodule

module booth_encoder_radix4 (
    input  signed [ 7:0] A,
    input         [ 2:0] code,
    output reg    [15:0] PP,
    output reg           neg
);
    wire signed [15:0] A_ext;
    wire signed [15:0] A_2x;
    assign A_ext = {{8{A[7]}}, A};
    assign A_2x  = A_ext << 1;

    always @(*) begin
        case (code)
            3'b000, 3'b111: begin
                PP  = 16'b0;
                neg = 0;
            end
            3'b001, 3'b010: begin
                PP  = A_ext;
                neg = 0;
            end
            3'b011: begin
                PP  = A_2x;
                neg = 0;
            end
            3'b100: begin
                PP  = ~A_2x;
                neg = 1;
            end
            3'b101, 3'b110: begin
                PP  = ~A_ext;
                neg = 1;
            end
            default: begin
                PP  = 16'b0;
                neg = 0;
            end
        endcase
    end
endmodule

module carry_save_adder (
    input  [15:0] x,
    input  [15:0] y,
    input  [15:0] z,
    output [15:0] s,
    output [15:0] c
);
    assign s = x ^ y ^ z;
    assign c = (x & y) | (y & z) | (z & x);
endmodule

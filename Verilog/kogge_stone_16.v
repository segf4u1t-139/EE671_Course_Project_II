module kogge_stone_16 (
    A,
    B,
    sub_en,
    Sum_lsb,
    Sum_msb
);
    input [15:0] A, B;
    input sub_en;
    output [7:0] Sum_lsb, Sum_msb;

    wire [15:0] P[4:0];
    wire [15:0] G[4:0];
    wire [15:0] B_xor;
    wire [15:0] C_out_wire;

    assign B_xor = B ^ {16{sub_en}};

    assign P[0]  = A ^ B_xor;
    assign G[0]  = A & B_xor;
    genvar layer, current_bit;
    generate
        for (layer = 1; layer <= 4; layer = layer + 1) begin
            for (current_bit = 0; current_bit < 16; current_bit = current_bit + 1) begin
                if (current_bit < 2 ** (layer - 1)) begin
                    assign P[layer][current_bit] = P[layer-1][current_bit];
                    assign G[layer][current_bit] = G[layer-1][current_bit];
                end else begin
                    assign G[layer][current_bit]=G[layer-1][current_bit] | (G[layer-1][current_bit-2**(layer-1)] & P[layer-1][current_bit]);
                    assign P[layer][current_bit]=P[layer-1][current_bit-2**(layer-1)] & P[layer-1][current_bit];
                end
            end
        end
    endgenerate

    generate
        for (current_bit = 0; current_bit < 16; current_bit = current_bit + 1) begin
            assign C_out_wire[current_bit] = G[4][current_bit] | (P[4][current_bit] & sub_en);
        end
    endgenerate

    assign Sum_lsb = P[0][7:0] ^ {C_out_wire[6:0], sub_en};
    assign Sum_msb = P[0][15:8] ^ {C_out_wire[14:7]};

endmodule

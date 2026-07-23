module kogge_stone_8_16 (
    input [7:0] A,
    input [7:0] B,
    input sub_en,
    output [7:0] Sum_lsb,
    output [7:0] Sum_msb
);
    wire [15:0] A_ext = {{8{A[7]}}, A};
    wire [15:0] B_ext = {{8{B[7]}}, B};

    wire [15:0] C_out_wire, B_xor;

    wire [15:0] P[4:0];
    wire [15:0] G[4:0];

    assign B_xor = B_ext ^ {16{sub_en}};
    assign P[0]  = A_ext ^ B_xor;
    assign G[0]  = A_ext & B_xor;

    genvar layer, current_bit;
    generate
        for (layer = 1; layer <= 4; layer = layer + 1) begin : layers
            for (current_bit = 0; current_bit < 16; current_bit = current_bit + 1) begin : bits
                if (current_bit < 2 ** (layer - 1)) begin
                    assign P[layer][current_bit] = P[layer-1][current_bit];
                    assign G[layer][current_bit] = G[layer-1][current_bit];
                end else if (current_bit < 2 ** (layer)) begin
                    assign G[layer][current_bit] = G[layer-1][current_bit] | (G[layer-1][current_bit-2**(layer-1)] & P[layer-1][current_bit]);
                    assign P[layer][current_bit] = P[layer-1][current_bit];
                end else begin
                    assign G[layer][current_bit] = G[layer-1][current_bit] | (G[layer-1][current_bit-2**(layer-1)] & P[layer-1][current_bit]);
                    assign P[layer][current_bit] = P[layer-1][current_bit-2**(layer-1)] & P[layer-1][current_bit];
                end
            end
        end
    endgenerate

    generate
        for (current_bit = 0; current_bit < 16; current_bit = current_bit + 1) begin : carry_out
            assign C_out_wire[current_bit] = G[4][current_bit] | (P[4][current_bit] & (current_bit==0 ? sub_en : C_out_wire[current_bit-1]));
        end
    endgenerate

    assign Sum_lsb = P[0][7:0] ^ {C_out_wire[6:0], sub_en};
    assign Sum_msb = P[0][15:8] ^ {C_out_wire[14:7]};

endmodule

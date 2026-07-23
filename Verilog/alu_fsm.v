module alu (
    input wire clk,
    input wire reset,
    input wire enable,
    input wire [2:0] opcode,
    output reg order_err,
    output reg singular_err,
    output reg done_final,

    input wire [7:0] data_in, 
    input wire write_en,
    output reg [7:0] result_out,
    output reg result_valid
);
    reg signed [7:0] mem[36:-2];
    reg signed [6:0] write_ptr;
    reg signed [6:0] read_ptr;
    parameter [2:0] add = 3'b000, sub = 3'b001, mul = 3'b010, t = 3'b011, inv = 3'b100;
    reg [3:0] state, next_state;
    
    reg [3:0] index_count;
    reg signed [15:0] det_accum;
    localparam [3:0] s0 = 4'd0, 
                     s_addsub_order_check = 4'd1, 
                     s_mul_order_check = 4'd2, 
                     s_inv_order_check = 4'd3,
                     s_add = 4'd4, 
                     s_sub = 4'd5, 
                     s_mul = 4'd6, 
                     s_t = 4'd7,
                     s_inv3 = 4'd8,
                     s_mul2 = 4'd9,
                     s_mul_write=4'd10,
                     s_done_pulse=4'd11,
                     s_stream=4'd12;
    reg mux_en;
    reg mul_start;
    wire [8:0] mul_valid_mask;
    reg mul_done;
    wire [7:0] mat_mul_in_left [2:0];
    wire [7:0] mat_mul_in_up [2:0];
    wire [143:0] data_src_0, data_src_1, data_src_2, data_src_3;
    wire [15:0] alu_result;
    wire [15:0] t_result;
    wire [15:0] inv_result;
    
    reg signed [7:0] mult_input_element;
    wire signed [15:0] mult_product;
    wire signed [7:0]  accum_sum_lsb, accum_sum_msb;
    wire signed [15:0] accum_sum_combined;
    
    integer k;
    always @(posedge clk) begin
        if (reset) begin
            write_ptr <= 36;
            read_ptr  <= 17;
            det_accum <= 0;
            mem[-1]   <= 0; 
            mem[-2]   <= 0;
        end else begin
            if (write_en) begin
                mem[write_ptr] <= data_in;
                if (write_ptr > -3) write_ptr <= write_ptr - 1; 
            end 
            else if (mux_en) begin
                for (k = 0; k < 9; k = k + 1) begin
                    if (k == index_count || opcode == mul) begin
                        case (opcode)
                            add, sub: begin 
                                mem[17 - k*2] <= data_src_0[(k*16 + 8) +: 8];
                                mem[16 - k*2] <= data_src_0[(k*16)     +: 8];
                            end
                            mul: begin
                                mem[17 - k*2] <= data_src_1[(k*16 + 8) +: 8];
                                mem[16 - k*2] <= data_src_1[(k*16)     +: 8];
                            end
                            t: begin
                                mem[17 - k*2] <= data_src_2[(k*16 + 8) +: 8];
                                mem[16 - k*2] <= data_src_2[(k*16)     +: 8];
                            end
                            inv: begin
                                mem[17 - k*2] <= data_src_3[(k*16 + 8) +: 8];
                                mem[16 - k*2] <= data_src_3[(k*16)     +: 8];
                            end
                        endcase
                    end
                end
            end
            
            if (state == s_inv3 && index_count == 9) begin
                 mem[-1] <= det_accum[15:8];
                 mem[-2] <= det_accum[7:0];
            end
            
            if (state == s0) begin
                det_accum <= 0;
            end
            else if (state == s_inv3) begin
                if (index_count == 0 || index_count == 1 || index_count == 2) begin
                   det_accum <= accum_sum_combined;
                end
            end

            if (state == s_stream) begin
                read_ptr <= read_ptr - 1;
            end else if (state == s0) begin
                read_ptr <= 17;
            end
        end
    end

    wire [3:0] target_idx;
    assign target_idx[0] = index_count[0];
    assign target_idx[3] = index_count[3];
    assign target_idx[1] = index_count[1] ^ index_count[0];
    assign target_idx[2] = index_count[2] ^ (index_count[1] & ~index_count[0]);

    reg signed [7:0] det_in_a, det_in_b, det_in_c, det_in_d;
    wire signed [15:0] det_minor;
    
    det_2x2 inst_det (
        .a(det_in_a), .b(det_in_b), .c(det_in_c), .d(det_in_d), 
        .det(det_minor)
    );
    always @(*) begin
        case (target_idx)
            4'd0: begin det_in_a=mem[31];
                det_in_b=mem[30]; det_in_c=mem[28]; det_in_d=mem[27]; end 
            4'd1: begin det_in_a=mem[32]; det_in_b=mem[30];
                det_in_c=mem[29]; det_in_d=mem[27]; end 
            4'd2: begin det_in_a=mem[32]; det_in_b=mem[31]; det_in_c=mem[29];
                det_in_d=mem[28]; end 
            4'd3: begin det_in_a=mem[34];
                det_in_b=mem[33]; det_in_c=mem[28]; det_in_d=mem[27]; end 
            4'd4: begin det_in_a=mem[35]; det_in_b=mem[33];
                det_in_c=mem[29]; det_in_d=mem[27]; end 
            4'd5: begin det_in_a=mem[35]; det_in_b=mem[34]; det_in_c=mem[29];
                det_in_d=mem[28]; end 
            4'd6: begin det_in_a=mem[34];
                det_in_b=mem[33]; det_in_c=mem[31]; det_in_d=mem[30]; end 
            4'd7: begin det_in_a=mem[35]; det_in_b=mem[33];
                det_in_c=mem[32]; det_in_d=mem[30]; end 
            4'd8: begin det_in_a=mem[35]; det_in_b=mem[34]; det_in_c=mem[32];
                det_in_d=mem[31]; end 
            default: begin det_in_a=0; det_in_b=0; det_in_c=0; det_in_d=0;
            end
        endcase
    end

    assign inv_result = (index_count[0]) ? -det_minor : det_minor;

    kogge_stone_8_16 inst_addsub (
        .A(mem[35-index_count]),
        .B(mem[26-index_count]),
        .sub_en(opcode[0]),
        .Sum_lsb(alu_result[7:0]),
        .Sum_msb(alu_result[15:8])
    );
    


    always @(*) begin
        case(index_count)
            4'd0: mult_input_element = mem[35];
            4'd1: mult_input_element = mem[32];
            4'd2: mult_input_element = mem[29];
            default: mult_input_element = 8'd0;
        endcase
    end

    wallace_booth_multiplier det_mult_inst (
        .A(mult_input_element),
        .B(inv_result[7:0]), 
        .P(mult_product)
    );
    kogge_stone_16 det_adder_inst (
        .A(det_accum),
        .B(mult_product),
        .sub_en(1'b0),
        .Sum_lsb(accum_sum_lsb),
        .Sum_msb(accum_sum_msb)
    );
    assign accum_sum_combined = {accum_sum_msb, accum_sum_lsb};

    assign data_src_0 = {9{alu_result}};
    assign t_result = {{8{mem[35-target_idx][7]}}, mem[35-target_idx]};
    assign data_src_2 = {9{t_result}};   
    assign data_src_3 = {9{inv_result}};

    systolic_entry_module left_entry_1(.clk(clk), .reset(reset), .start(mul_start), .skew(2'b00), .data_in_packed({mem[33],mem[34],mem[35]}), .data_out(mat_mul_in_left[2]));
    systolic_entry_module left_entry_2(.clk(clk), .reset(reset), .start(mul_start), .skew(2'b01), .data_in_packed({mem[30],mem[31],mem[32]}), .data_out(mat_mul_in_left[1]));
    systolic_entry_module left_entry_3(.clk(clk), .reset(reset), .start(mul_start), .skew(2'b10), .data_in_packed({mem[27],mem[28],mem[29]}), .data_out(mat_mul_in_left[0]));
    systolic_entry_module up_entry_1(.clk(clk), .reset(reset), .start(mul_start), .skew(2'b00), .data_in_packed({mem[20], mem[23], mem[26]}), .data_out(mat_mul_in_up[2]));
    systolic_entry_module up_entry_2(.clk(clk), .reset(reset), .start(mul_start), .skew(2'b01), .data_in_packed({mem[19], mem[22], mem[25]}), .data_out(mat_mul_in_up[1]));
    systolic_entry_module up_entry_3(.clk(clk), .reset(reset), .start(mul_start), .skew(2'b10), .data_in_packed({mem[18], mem[21], mem[24]}), .data_out(mat_mul_in_up[0]));

    wire mul_done_wire;
    matrix_multiplier_4x4 mat_mul_1(
        .clk(clk), .reset(reset),
        .M(3'b011), .N(3'b011), .P(3'b011),
        .left_in_packed({mat_mul_in_left[0], mat_mul_in_left[1], mat_mul_in_left[2]}),
        .up_in_packed({mat_mul_in_up[0], mat_mul_in_up[1], mat_mul_in_up[2]}),
        .start(mul_start),
        .all_results(data_src_1),
        .result_valid_mask(mul_valid_mask),
        .done(mul_done_wire)
    );

    always @(posedge clk) begin
        mul_done <= mul_done_wire;
        if (reset) begin
            state <= s0;
            index_count <= 0;
        end else begin
            state <= next_state;
            if (state == s_add || state == s_sub || state == s_t || state == s_inv3) begin
                if (index_count < 9) index_count <= index_count + 1;
                else index_count <= 0;
            end else begin
                index_count <= 0;
            end
        end
    end

    always @(*) begin
        mux_en = 0;
        done_final = 0;
        order_err = 0;
        singular_err = 0;
        mul_start = 0;
        result_out = 0;
        result_valid = 0;
        
        next_state = state;
        case (state)
            s0: begin
                if (enable) begin
                    case (opcode)
                        add, sub: next_state = s_addsub_order_check;
                        mul:      next_state = s_mul_order_check;
                        inv:      next_state = s_inv_order_check;
                        t:        next_state = s_t;
                        default:  next_state = s0;
                    endcase
                end
            end

            s_addsub_order_check: begin
                if ((mem[36][7:6] != mem[36][5:4]) | (mem[36][3:2] != mem[36][1:0])) begin
                    order_err  = 1;
                    next_state = s0;
                end else begin
                    if (opcode == add) next_state = s_add;
                    else next_state = s_sub;
                end
            end

            s_mul_order_check: begin
                if (mem[36][3:2] != mem[36][5:4]) begin
                    order_err  = 1;
                    next_state = s0;
                end else begin
                    next_state = s_mul;
                end
            end

            s_inv_order_check: begin
                if (mem[36][7:6] != mem[36][3:2]) begin
                    order_err  = 1;
                    next_state = s0;
                end else begin
                    next_state = s_inv3;
                end
            end

            s_add, s_sub, s_t, s_inv3: begin
                mux_en = 1;
            end

            s_mul: begin
                mul_start = 1;
                next_state = s_mul2;
            end

            s_mul2: begin
                mul_start = 0;
                if (mul_done == 1) begin
                    next_state = s_mul_write;
                end
            end
            
            s_mul_write: begin
                mux_en = 1;
                next_state = s_done_pulse;
            end
            
            s_done_pulse: begin
                done_final = 1;
                if (det_accum == 0 && opcode == inv) singular_err = 1;
                next_state = s_stream;
            end

            s_stream: begin
                result_valid = 1;
                if (det_accum == 0 && opcode == inv) singular_err = 1;
                result_out = mem[read_ptr];
                if (read_ptr == -2) begin
                    next_state = s0;
                end else begin
                    next_state = s_stream;
                end
            end
        endcase

        if (state == s_add || state == s_sub || state == s_t || state == s_inv3) begin
            if (index_count == 9) begin
                mux_en = 0;
                if (state == s_inv3 && det_accum == 0) singular_err = 1;
                next_state = s_done_pulse;
            end
        end
    end

endmodule

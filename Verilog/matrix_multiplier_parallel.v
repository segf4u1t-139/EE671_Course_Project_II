module matrix_multiplier_4x4 #(
    parameter INT_SIZE = 8
)(
    input  wire clk,
    input  wire reset,
     
    input  wire [2:0] N,
    input  wire [2:0] M,
    input  wire [2:0] P,
    
    input  wire [INT_SIZE*3-1:0] left_in_packed, 
    input  wire [INT_SIZE*3-1:0] up_in_packed,
    
    input  wire start, 

    output wire [9*(2*INT_SIZE)-1:0] all_results,
    
    output wire [8:0]                result_valid_mask,
    
    output reg                        done
);
    reg [INT_SIZE-1:0] left_in_reg [0:2];
    reg [INT_SIZE-1:0] up_in_reg   [0:2];
    reg                start_reg;
    always @(posedge clk) begin
        if (reset) begin
            start_reg <= 0;
            left_in_reg[0]<={INT_SIZE{1'b0}};
            left_in_reg[1]<={INT_SIZE{1'b0}};
            left_in_reg[2]<={INT_SIZE{1'b0}};
            up_in_reg[0]<={INT_SIZE{1'b0}};
            up_in_reg[1]<={INT_SIZE{1'b0}};
            up_in_reg[2]<={INT_SIZE{1'b0}};
        end 
        else begin
            start_reg <= start;
            left_in_reg[0] <= left_in_packed[1*INT_SIZE-1 : 0*INT_SIZE];
            left_in_reg[1] <= left_in_packed[2*INT_SIZE-1 : 1*INT_SIZE];
            left_in_reg[2] <= left_in_packed[3*INT_SIZE-1 : 2*INT_SIZE];
            up_in_reg[0]   <= up_in_packed[1*INT_SIZE-1 : 0*INT_SIZE];
            up_in_reg[1]   <= up_in_packed[2*INT_SIZE-1 : 1*INT_SIZE];
            up_in_reg[2]   <= up_in_packed[3*INT_SIZE-1 : 2*INT_SIZE];
        end
    end

    reg [4:0] timer;
    reg       running;
    wire pe_start_pulse = start_reg;
    wire [INT_SIZE-1:0] h_wires [0:2][0:3]; 
    wire [INT_SIZE-1:0] v_wires [0:3][0:2];
    wire [2*INT_SIZE-1:0] pe_res_flat [0:8];
    wire                  pe_done_flat [0:8];
    genvar r, c;
    generate
        for (r = 0; r < 3; r = r + 1) begin : rows
            assign h_wires[r][0] = left_in_reg[r];
            for (c = 0; c < 3; c = c + 1) begin : cols
                if (r == 0) assign v_wires[0][c] = up_in_reg[c];
                wire [3:0] specific_pe_steps = N+r+c;
                process_element #(.INT_SIZE(INT_SIZE)) pe (
                    .clk(clk),
                    .reset(reset),
                    .enable(pe_start_pulse),
                    .num_steps(specific_pe_steps),
                    .up(v_wires[r][c]),
                    .left(h_wires[r][c]),
                    .down(v_wires[r+1][c]),
                    .right(h_wires[r][c+1]),
                    .output_val(pe_res_flat[r*3 + c]),
                    .output_done(pe_done_flat[r*3 + c])
                );
                assign all_results[((r*3+c)+1)*(2*INT_SIZE)-1 : (r*3+c)*(2*INT_SIZE)] = pe_res_flat[r*3 + c];
                assign result_valid_mask[r*3 + c] = pe_done_flat[r*3 + c];
            end
        end
    endgenerate

    always @(posedge clk) begin
        if (reset) begin
            timer          <= 0;
            running        <= 0;
            done           <= 0;
        end else begin
            if (start) begin
                running        <= 1;
                timer          <= 0;
                done           <= 0;
            end
            
            if (running) begin
                timer <= timer + 1;
                if (timer == 10) begin
                    running <= 0;
                    done    <= 1;
                end
            end
        end
    end

endmodule

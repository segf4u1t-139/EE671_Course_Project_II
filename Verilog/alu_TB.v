`timescale 1ns / 1ps

module tb_matrix_alu_tough;

    reg clk, reset, enable;
    reg [2:0] opcode;
    wire order_err, singular_err, done;
    reg [7:0] tb2alu_data;
    reg tb2alu_en;
    wire [7:0] alu2tb_data;
    wire alu2tb_valid;
    reg [7:0] tbmem [36:-2];
    reg signed [6:0] recv_ptr;
    integer recv_count;

    parameter [2:0] ADD=3'b000, SUB=3'b001, MUL=3'b010, TRANS=3'b011, INV=3'b100;
    alu uut (
        .clk(clk),
        .reset(reset),
        .enable(enable),
        .opcode(opcode),
        .order_err(order_err),
        .singular_err(singular_err),
        .done_final(done),
        .data_in(tb2alu_data),
        .write_en(tb2alu_en),
        .result_out(alu2tb_data),
        .result_valid(alu2tb_valid)
    );
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    always @(posedge clk) begin
        if (reset) begin
            recv_ptr <= 17;
            recv_count <= 0;
        end else if (alu2tb_valid) begin
            tbmem[recv_ptr] <= alu2tb_data;
            recv_ptr <= recv_ptr - 1;
            recv_count <= recv_count + 1;
        end
    end

    integer i, j;
    reg signed [7:0] data_A [2:0][2:0];
    reg signed [7:0] data_B [2:0][2:0];

    initial begin
        $dumpfile("alu_test_tough.vcd");
        $dumpvars(0, tb_matrix_alu_tough);
        
        reset = 1; enable = 0; opcode = 0; tb2alu_en = 0;
        #20;
        reset = 0;
        #10;

        $display("----------------------------------------------------------------");
        $display("STARTING TOUGH ALU TESTBENCH");
        $display("----------------------------------------------------------------");

        $display("\nTEST 1: Addition (3x3 Linear)");
        init_data_linear(); 
        load_alu_mem_3x3(3, 3, 3, 3); 
        wr_to_alu_mem();
        opcode = ADD;
        enable_pulse();
        wait(done);
        re_from_alu_mem();
        verify_add_sub(0);
        $display("\nTEST 2: Subtraction (3x3 Linear)");
        opcode = SUB;
        wr_to_alu_mem(); 
        enable_pulse();
        wait(done);
        re_from_alu_mem();
        verify_add_sub(1); 

        $display("\nTEST 3: Multiplication (3x3 Identity)");
        clear_data();
        data_A[0][0]=1; data_A[1][1]=1; data_A[2][2]=1;
        data_B[0][0]=1; data_B[0][1]=2; data_B[0][2]=3;
        data_B[1][0]=4; data_B[1][1]=5; data_B[1][2]=6;
        data_B[2][0]=7; data_B[2][1]=8; data_B[2][2]=9;
        load_alu_mem_3x3(3,3,3,3);
        wr_to_alu_mem();
        opcode = MUL;
        enable_pulse();
        wait(done);
        re_from_alu_mem();
        verify_result_matches_B();

        $display("\nTEST 4: Multiplication (3x3 Standard)");
        clear_data();
        init_data_linear(); 
        clear_B();
        data_B[0][0]=1; data_B[1][1]=2; data_B[2][2]=3;
        load_alu_mem_3x3(3,3,3,3);
        wr_to_alu_mem();
        opcode = MUL;
        enable_pulse();
        wait(done);
        re_from_alu_mem();
        check_cell(0,0, 1);
        check_cell(0,1, 4);
        check_cell(2,2, 27);
        $display("\nTEST 5: Transpose");
        init_data_linear(); 
        load_alu_mem_3x3(3,3,3,3);
        wr_to_alu_mem();
        opcode = TRANS;
        enable_pulse();
        wait(done);
        re_from_alu_mem();
        check_cell(0,1, 4);
        check_cell(1,0, 2);

        $display("\nTEST 6: Inverse (2x2 Padded)");
        clear_data();
        data_A[0][0]=4; data_A[0][1]=7;
        data_A[1][0]=2; data_A[1][1]=6;
        load_alu_mem_with_padding(2, 2);
        wr_to_alu_mem();
        opcode = INV;
        enable_pulse();
        wait(done);
        re_from_alu_mem();
        if (get_det(0) == 10) $display("PASS: Determinant is 10");
        else $display("FAIL: Determinant is %d (Expected 10)", get_det(0));
        check_cell(0,0, 6);  
        check_cell(0,1, -7);
        check_cell(1,0, -2); 
        check_cell(1,1, 4); 


        $display("\nTEST 7: Signed Arithmetic (10 - 20 = -10)");
        init_data_constant_A(10);
        init_data_constant_B(20);
        load_alu_mem_3x3(3,3,3,3);
        wr_to_alu_mem();
        opcode = SUB;
        enable_pulse();
        wait(done);
        re_from_alu_mem();
        check_cell(0,0, -10);
        check_cell(2,2, -10);
        $display("\nTEST 8: Large Number Multiplication (Result 30,000)");
        init_data_constant_A(100);
        init_data_constant_B(100);
        load_alu_mem_3x3(3,3,3,3);
        wr_to_alu_mem();
        opcode = MUL;
        enable_pulse();
        wait(done);
        re_from_alu_mem();
        check_cell(0,0, 30000); 
        check_cell(1,1, 30000);
        $display("\nTEST 9: Zero Matrix Multiplication");
        init_data_linear();
        clear_B(); 
        load_alu_mem_3x3(3,3,3,3);
        wr_to_alu_mem();
        opcode = MUL;
        enable_pulse();
        wait(done);
        re_from_alu_mem();
        check_cell(0,0, 0);
        check_cell(2,2, 0);

        $display("\nTEST 10: Singular Matrix Error Check");
        init_data_constant_A(1); 
        load_alu_mem_with_padding(2, 2); 
        wr_to_alu_mem();
        opcode = INV;
        enable_pulse();
        wait(done);
        if (singular_err == 1) $display("PASS: Singular Error Asserted correctly.");
        else $display("FAIL: Singular Error NOT asserted. Det: %d", get_det(0));
        re_from_alu_mem();
        $display("\nTEST 11: Order Error Check (Mismatch Dimensions)");
        init_data_linear();
        load_alu_mem_3x3(3,3,2,3); 
        wr_to_alu_mem();
        opcode = MUL;
        enable_pulse();
        repeat(1) @(posedge clk);
        if (order_err == 1) $display("PASS: Order Error Asserted correctly.");
        else $display("FAIL: Order Error NOT asserted.");
        reset = 1; #10;
        reset = 0;

        $display("\nTEST 12: Negative Result (-100 - 100 = -200)");
        init_data_constant_A(-100);
        init_data_constant_B(100);
        load_alu_mem_3x3(3,3,3,3);
        wr_to_alu_mem();
        opcode = SUB;
        enable_pulse();
        wait(done);
        re_from_alu_mem();
        check_cell(0,0, -200);
        check_cell(2,2, -200);
        $display("\nTEST 13: Mixed Sign Multiplication (A * -I)");
        init_data_linear();
        clear_B();
        data_B[0][0]=-1; data_B[1][1]=-1; data_B[2][2]=-1;
        load_alu_mem_3x3(3,3,3,3);
        wr_to_alu_mem();
        opcode = MUL;
        enable_pulse();
        wait(done);
        re_from_alu_mem();
        check_cell(0,0, -1);
        check_cell(0,1, -2);
        check_cell(2,2, -9);
        $display("\nTEST 14: Overflow Check (Expect Wrap to -17149)");
        init_data_constant_A(127);
        init_data_constant_B(127);
        load_alu_mem_3x3(3,3,3,3);
        wr_to_alu_mem();
        opcode = MUL;
        enable_pulse();
        wait(done);
        re_from_alu_mem();
        check_cell(0,0, -17149);
        $display("\nTEST 15: Transpose Asymmetric Mixed Signs");
        clear_data();
        data_A[0][0]=1;  data_A[0][1]=-2; data_A[0][2]=3;
        data_A[1][0]=-4; data_A[1][1]=5;  data_A[1][2]=-6;
        data_A[2][0]=7;  data_A[2][1]=-8; data_A[2][2]=9;
        load_alu_mem_3x3(3,3,3,3);
        wr_to_alu_mem();
        opcode = TRANS;
        enable_pulse();
        wait(done);
        re_from_alu_mem();
        check_cell(0,1, -4);
        check_cell(1,0, -2);
        check_cell(0,2, 7);

        $display("\nTEST 16: Inverse Negative Diagonal");
        clear_data();
        data_A[0][0]=-2; data_A[0][1]=0;
        data_A[1][0]=0;  data_A[1][1]=-4;
        load_alu_mem_with_padding(2, 2);
        wr_to_alu_mem();
        opcode = INV;
        enable_pulse();
        wait(done);
        re_from_alu_mem();
        if (get_det(0) == 8) $display("PASS: Determinant is 8");
        else $display("FAIL: Determinant is %d (Expected 8)", get_det(0));
        check_cell(0,0, -4);
        check_cell(1,1, -2);
        $display("\n----------------------------------------------------------------");
        $display("TOUGH TEST COMPLETE");
        $display("----------------------------------------------------------------");
        $finish;
    end

    task enable_pulse;
        begin
            @(negedge clk);
            enable = 1;
            @(negedge clk);
            enable = 0;
        end
    endtask

    task wr_to_alu_mem;
        integer idx;
        begin
            reset = 1;
            @(negedge clk);
            reset = 0;
            @(negedge clk);

            for (idx = 36; idx >= 18; idx = idx - 1) begin
                tb2alu_data = tbmem[idx];
                tb2alu_en = 1;
                @(negedge clk); 
            end
            tb2alu_en = 0;
            @(negedge clk);
        end
    endtask

    task re_from_alu_mem;
        begin
            fork : wait_stream
                begin
                    wait(recv_count == 20);
                    disable wait_stream; 
                end
                
                begin
                    #10000;
                    $display("Error: Timeout waiting for ALU stream. Count stuck at %d", recv_count);
                    disable wait_stream; 
                end
            join
            
            @(negedge clk);
        end
    endtask

    task init_data_linear;
        integer r, c;
        begin
            for(r=0; r<3; r=r+1) begin
                for(c=0; c<3; c=c+1) begin
                    data_A[r][c] = (r*3)+c+1;
                    data_B[r][c] = (r*3)+c+1;
                end
            end
        end
    endtask

    task init_data_constant_A;
        input integer val;
        integer r, c;
        begin
            for(r=0; r<3; r=r+1) begin
                for(c=0; c<3; c=c+1) begin
                    data_A[r][c] = val;
                end
            end
        end
    endtask

    task init_data_constant_B;
        input integer val;
        integer r, c;
        begin
            for(r=0; r<3; r=r+1) begin
                for(c=0; c<3; c=c+1) begin
                    data_B[r][c] = val;
                end
            end
        end
    endtask

    task clear_data;
        integer r, c;
        begin
            for(r=0; r<3; r=r+1) begin
                for(c=0; c<3; c=c+1) begin
                    data_A[r][c] = 0;
                    data_B[r][c] = 0;
                end
            end
        end
    endtask

    task clear_B;
        integer r, c;
        begin
            for(r=0; r<3; r=r+1) begin
                for(c=0; c<3; c=c+1) begin
                    data_B[r][c] = 0;
                end
            end
        end
    endtask

    task load_alu_mem_3x3;
        input [1:0] ra, ca, rb, cb;
        integer r, c, idx;
        begin
            tbmem[36] = {ra, ca, rb, cb};
            idx = 35;
            for(r=0; r<3; r=r+1) begin
                for(c=0; c<3; c=c+1) begin
                    tbmem[idx] = data_A[r][c];
                    idx = idx - 1;
                end
            end
            idx = 26;
            for(r=0; r<3; r=r+1) begin
                for(c=0; c<3; c=c+1) begin
                    tbmem[idx] = data_B[r][c];
                    idx = idx - 1;
                end
            end
        end
    endtask

    task load_alu_mem_with_padding;
        input [1:0] rows, cols; 
        integer r, c, idx;
        reg signed [7:0] val;
        begin
             tbmem[36] = {rows, 2'b00, cols, 2'b00};
             idx = 35;
             for(r=0; r<3; r=r+1) begin
                for(c=0; c<3; c=c+1) begin
                    if (r < rows && c < cols) val = data_A[r][c];
                    else if (r == 2 && c == 2) val = 1; 
                    else val = 0;
                    tbmem[idx] = val;
                    idx = idx - 1;
                end
             end
        end
    endtask

    task verify_add_sub;
        input is_sub;
        integer r, c;
        reg signed [15:0] exp;
        reg signed [15:0] act;
        begin
            for(r=0; r<3; r=r+1) begin
                for(c=0; c<3; c=c+1) begin
                    if (!is_sub) exp = data_A[r][c] + data_B[r][c];
                    else         exp = data_A[r][c] - data_B[r][c];
                    
                    act = get_result_C(r, c);
                    if (act !== exp) 
                        $display("FAIL [%0d][%0d]: Exp %d, Got %d", r, c, exp, act);
                end
            end
            $display("Add/Sub Verification Done.");
        end
    endtask

    task verify_result_matches_B;
        integer r, c;
        reg signed [15:0] act;
        begin
            for(r=0; r<3; r=r+1) begin
                for(c=0; c<3; c=c+1) begin
                    act = get_result_C(r, c);
                    if (act !== data_B[r][c])
                         $display("FAIL [%0d][%0d]: Exp %d, Got %d", r, c, data_B[r][c], act);
                end
            end
            $display("Multiplication Identity Check Done.");
        end
    endtask

    task check_cell;
        input integer r, c;
        input integer expected;
        reg signed [15:0] act;
        begin
            act = get_result_C(r, c);
            if (act !== expected)
                $display("FAIL [%0d][%0d]: Exp %d, Got %d", r, c, expected, act);
            else
                $display("PASS [%0d][%0d]: Got %d", r, c, act);
        end
    endtask

    function signed [15:0] get_result_C;
        input integer r, c;
        integer flat_idx;
        integer mem_idx_hi;
        begin
            flat_idx = r*3 + c;
            mem_idx_hi = 17 - (flat_idx * 2);
            get_result_C = {tbmem[mem_idx_hi], tbmem[mem_idx_hi-1]};
        end
    endfunction
    
    function signed [15:0] get_det;
        input integer dummy;
        begin
            get_det = {tbmem[-1], tbmem[-2]};
        end
    endfunction

endmodule

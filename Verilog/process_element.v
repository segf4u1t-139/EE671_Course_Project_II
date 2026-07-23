module process_element #(
    parameter INT_SIZE = 8
)( 
    input  wire                  clk,
    input  wire                  reset,
    input  wire                  enable,      
    input  wire [3:0]            num_steps,   
    input  wire [INT_SIZE-1:0]   up,
    input  wire [INT_SIZE-1:0]   left,
    output reg  [INT_SIZE-1:0]   down,
    output reg  [INT_SIZE-1:0]   right,
    output reg  [2*INT_SIZE-1:0] output_val,
    output reg                   output_done
);
    reg [3:0]            counter;
    reg                  active;
    reg [2*INT_SIZE-1:0] accumulator;  

    wire [2*INT_SIZE-1:0] mult_res;
    wire [2*INT_SIZE-1:0] add_res;
    wire [7:0] out_lsb, out_msb;

    wallace_booth_multiplier mult (.A(up), .B(left), .P(mult_res));
    kogge_stone_16 adder(.A(accumulator), .B(mult_res), .sub_en(1'b0), .Sum_lsb(out_lsb), .Sum_msb(out_msb));
    assign add_res = {out_msb, out_lsb};
    always @(posedge clk) begin
        if (reset) begin
            active      <= 0;
            counter     <= 0;
            accumulator <= 0;
            output_done <= 0;
            output_val  <= 0;
            down        <= 0;
            right       <= 0;
        end
        else begin
            down  <= up;
            right <= left;

            if (enable) begin
                active      <= 1;
                counter     <= num_steps - 1; 
                accumulator <= mult_res;
                output_done <= 0;
            end
            else if (active) begin
                if (counter > 0) begin
                    accumulator <= add_res;
                    counter     <= counter - 1;
                end
                
                if (counter == 0) begin
                    active      <= 0;
                    output_done <= 1;       
                    output_val  <= add_res;
                end
            end
        end
    end

endmodule

module systolic_entry_module #(
    parameter INT_SIZE = 8
)(
    input  wire                  clk,
    input  wire                  reset,
    input  wire                  start,
    input  wire [1:0]            skew,
    input  wire [3*INT_SIZE-1:0] data_in_packed,
    output reg  [INT_SIZE-1:0]   data_out
);
    reg [INT_SIZE-1:0] buffer [0:2];
    reg       active;
    reg [2:0] cycle_count;

    wire [INT_SIZE-1:0] in_unpacked [0:2];
    assign in_unpacked[0] = data_in_packed[1*INT_SIZE-1 : 0*INT_SIZE];
    assign in_unpacked[1] = data_in_packed[2*INT_SIZE-1 : 1*INT_SIZE];
    assign in_unpacked[2] = data_in_packed[3*INT_SIZE-1 : 2*INT_SIZE];

    always @(posedge clk) begin
        if (reset) begin
            active         <= 0;
            cycle_count    <= 0;
            buffer[0]      <= 0;
            buffer[1]      <= 0;
            buffer[2]      <= 0;
        end 
        else begin
            if (start) begin
                buffer[0]   <= in_unpacked[0];
                buffer[1]   <= in_unpacked[1];
                buffer[2]   <= in_unpacked[2];
                active      <= 1;
                cycle_count <= 1;
            end 
            else if (active) begin
                cycle_count <= cycle_count + 1;
                if (cycle_count > (skew + 3)) begin
                    active <= 0;
                end
            end
        end
    end

    always @(*) begin
        data_out = {INT_SIZE{1'b0}};
        if (start) begin
            if (skew == 0) begin
                data_out = in_unpacked[0];
            end
        end
        else if (active) begin
            if (cycle_count >= skew && cycle_count < (skew + 3)) begin
                data_out = buffer[cycle_count - skew];
            end
            else begin
                data_out = {INT_SIZE{1'b0}};
            end 
        end
    end

endmodule

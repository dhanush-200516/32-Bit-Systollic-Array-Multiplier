// ---------------------------------------------------------------
// Module      : processing_element
// Description : This is one single cell of the systolic array.
//               It multiplies one bit of multiplicand with one bit
//               of multiplier and adds it to the incoming partial sum.
//               Every clock edge it also passes data to its neighbours.
// ---------------------------------------------------------------
module processing_element (
    input  wire         clk,
    input  wire         rst_n,

    input  wire         multiplicand_bit_input,   // one bit coming from left
    input  wire         multiplier_bit_input,     // one bit coming from top
    input  wire [63:0]  partial_sum_input,        // partial sum coming from top-left

    output reg          multiplicand_bit_output,  // passed to right neighbour
    output reg          multiplier_bit_output,    // passed to bottom neighbour
    output reg  [63:0]  partial_sum_output         // passed to bottom-right neighbour
);

    // main multiply accumulate logic, runs every clock edge
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            multiplicand_bit_output <= 1'b0;
            multiplier_bit_output   <= 1'b0;
            partial_sum_output      <= 64'd0;
        end else begin
            // multiply the two bits and add to incoming partial sum
            partial_sum_output      <= partial_sum_input + (multiplicand_bit_input & multiplier_bit_input);
            // simply forward the bits to neighbour cells
            multiplicand_bit_output <= multiplicand_bit_input;
            multiplier_bit_output   <= multiplier_bit_input;
        end
    end

endmodule

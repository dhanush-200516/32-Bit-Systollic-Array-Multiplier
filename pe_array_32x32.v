// ---------------------------------------------------------------
// Module      : pe_array_32x32
// Description : 32x32 grid of processing_element cells forming a
//               classic array-multiplier structure.
//
//               Row i broadcasts multiplicand_bit[i] rightward.
//               Column j broadcasts multiplier_bit[j] downward.
//               Partial sums flow diagonally top-left -> bottom-right;
//               PE(i,j) adds (multiplicand_bit[i] & multiplier_bit[j])
//               to the incoming diagonal partial sum, so each partial
//               product bit is injected at its correct bit-weight via
//               the diagonal accumulation chain (no separate alignment
//               network required).
//
//               NOTE: processing_element registers every output, so
//               this array is a fully pipelined (systolic) structure:
//               it takes 63 clock cycles for data entering at PE(0,0)
//               to reach the diagonal exit at PE(31,31), and the
//               correct final product only appears once all bits have
//               drained through. See top-level wrapper for bit-feed
//               and result-capture timing.
// ---------------------------------------------------------------
module pe_array_32x32 (
    input  wire         clk,
    input  wire         rst_n,

    input  wire [31:0]  multiplicand_bits_in,   // fed into left edge, one bit per row
    input  wire [31:0]  multiplier_bits_in,     // fed into top edge, one bit per column

    output wire [63:0]  diag_partial_sum_out [0:62]   // one partial-sum exit per anti-diagonal (row+col = 0..62)
);
    // wires between PEs
    wire        mcand_bit  [0:31][0:32];   // [row][col], col 0..31 = inputs, col 32 unused sink
    wire        mult_bit   [0:32][0:31];   // [row][col], row 0..31 = inputs, row 32 unused sink
    wire [63:0] psum_out   [0:31][0:31];   // psum_out[i][j] = registered output of PE(i,j)
    wire [63:0] psum_in    [0:31][0:31];   // psum_in[i][j]  = partial_sum_input fed to PE(i,j)

    genvar r, c;

    generate
        for (r = 0; r < 32; r = r + 1) begin : mcand_feed
            assign mcand_bit[r][0] = multiplicand_bits_in[r];
        end
    endgenerate

    generate
        for (c = 0; c < 32; c = c + 1) begin : mult_feed
            assign mult_bit[0][c] = multiplier_bits_in[c];
        end
    endgenerate

    // Anti-diagonal chain: predecessor of PE(i,j) on diagonal d=i+j is
    // PE(i-1,j+1), since (i-1)+(j+1) = i+j = d. A diagonal starts (=0)
    // at the top row (i=0) or the right column (j=31).
    generate
        for (r = 0; r < 32; r = r + 1) begin : row
            for (c = 0; c < 32; c = c + 1) begin : col

                if (r == 0 || c == 31) begin : diag_start
                    assign psum_in[r][c] = 64'd0;
                end else begin : diag_chain
                    assign psum_in[r][c] = psum_out[r-1][c+1];
                end

                processing_element pe_inst (
                    .clk                      (clk),
                    .rst_n                    (rst_n),
                    .multiplicand_bit_input   (mcand_bit[r][c]),
                    .multiplier_bit_input     (mult_bit[r][c]),
                    .partial_sum_input        (psum_in[r][c]),
                    .multiplicand_bit_output  (mcand_bit[r][c+1]),
                    .multiplier_bit_output    (mult_bit[r+1][c]),
                    .partial_sum_output       (psum_out[r][c])
                );

            end
        end
    endgenerate

    // Diagonal exits: d=i+j exits at the last cell of that diagonal —
    // left column (j=0) for d=0..31, bottom row (i=31, j=1..31) for d=32..62.
    generate
        for (r = 0; r < 32; r = r + 1) begin : exit_left
            assign diag_partial_sum_out[r] = psum_out[r][0];
        end
        for (c = 1; c < 32; c = c + 1) begin : exit_bottom
            assign diag_partial_sum_out[31 + c] = psum_out[31][c];
        end
    endgenerate

endmodule

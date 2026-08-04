// ---------------------------------------------------------------
// Module      : systolic_array_top
// Description : Top-level wrapper around pe_array_32x32.
//
//               Feeds multiplicand/multiplier bits into the array's
//               left/top edges and collects the 63 diagonal partial
//               sums exiting along the bottom/right edges.
//
//               IMPORTANT: each diag_partial_sum_out[d] carries an
//               UNWEIGHTED accumulation along diagonal d (every PE
//               on that diagonal adds a raw 1-bit AND term at bit
//               position 0, not pre-shifted). To reconstruct the
//               true product, each diagonal's exit value must be
//               left-shifted by d bits before summing across all
//               63 diagonals. That shift+sum reduction happens here.
//
//               Latency: the array is a 63-stage-deep pipeline
//               (data entering PE(0,0) takes up to 63 clock edges
//               to reach the far diagonal exits), plus this module
//               registers the final sum on the next edge. The
//               'result_valid' output pulses one cycle after the
//               deepest diagonal's data has arrived, so downstream
//               logic (or a testbench) knows when 'product' is safe
//               to sample. This assumes multiplicand_bits_in /
//               multiplier_bits_in are held stable from the cycle
//               'start' is asserted until 'result_valid' pulses.
// ---------------------------------------------------------------
module systolic_array_top (
    input  wire         clk,
    input  wire         rst_n,

    input  wire         start,                 // pulse for 1 cycle to begin a multiply
    input  wire [31:0]  multiplicand_bits_in,   // must stay stable until result_valid
    input  wire [31:0]  multiplier_bits_in,     // must stay stable until result_valid

    output reg  [63:0]  product,
    output reg           result_valid
);

    wire [63:0] diag_out [0:62];

    pe_array_32x32 array_inst (
        .clk                    (clk),
        .rst_n                  (rst_n),
        .multiplicand_bits_in   (multiplicand_bits_in),
        .multiplier_bits_in     (multiplier_bits_in),
        .diag_partial_sum_out   (diag_out)
    );

    // latency counter: counts cycles since 'start' was asserted
    reg [6:0]  cycle_count;      // needs to count up to 63
    reg        running;

    localparam LATENCY = 7'd63;

    // combinational shift-and-sum reduction of the 63 diagonal outputs
    // NOTE: this is a wide combinational adder tree (63 operands, widest
    // shifted term up to 64+62 = 126 bits internally, truncated to the
    // low 64 bits for the final product). This is the most resource-
    // heavy part of this wrapper and a likely timing bottleneck at
    // synthesis -- flag this to revisit if STA shows it as the critical
    // path.
    integer d;
    reg [127:0] shifted_sum;

    always @(*) begin
        shifted_sum = 128'd0;
        for (d = 0; d < 63; d = d + 1) begin
            shifted_sum = shifted_sum + ({64'd0, diag_out[d]} << d);
        end
    end

    // single always block drives cycle_count, running, result_valid,
    // AND product -- avoids the multi-driver conflict that resulted
    // from splitting 'product' across two blocks in an earlier draft.
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            cycle_count  <= 7'd0;
            running      <= 1'b0;
            result_valid <= 1'b0;
            product      <= 64'd0;
        end else begin
            result_valid <= 1'b0; // default: pulse only for one cycle

            if (start) begin
                cycle_count <= 7'd0;
                running     <= 1'b1;
            end else if (running) begin
                if (cycle_count == LATENCY) begin
                    running      <= 1'b0;
                    result_valid <= 1'b1;
                    product      <= shifted_sum[63:0];
                end else begin
                    cycle_count <= cycle_count + 7'd1;
                end
            end
        end
    end

endmodule

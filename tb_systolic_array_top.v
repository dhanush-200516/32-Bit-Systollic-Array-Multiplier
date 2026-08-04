// ---------------------------------------------------------------
// Module      : tb_systolic_array_top
// Description : Testbench for systolic_array_top. Applies known
//               32-bit operand pairs, waits for result_valid, and
//               checks the 64-bit product against an independently
//               computed expected value (plain multiplication in
//               the testbench, NOT reusing any DUT logic).
//
//               Includes small numbers (easy to hand-verify), edge
//               cases (0, all-ones), and one larger pseudo-random
//               pair.
// ---------------------------------------------------------------
`timescale 1ns/1ps

module tb_systolic_array_top;

    reg         clk;
    reg         rst_n;
    reg         start;
    reg  [31:0] multiplicand_bits_in;
    reg  [31:0] multiplier_bits_in;

    wire [63:0] product;
    wire        result_valid;

    integer     errors;
    integer     test_num;
    reg  [63:0] expected;

    systolic_array_top dut (
        .clk                    (clk),
        .rst_n                  (rst_n),
        .start                  (start),
        .multiplicand_bits_in   (multiplicand_bits_in),
        .multiplier_bits_in     (multiplier_bits_in),
        .product                (product),
        .result_valid           (result_valid)
    );

    // 100 MHz clock
    always #5 clk = ~clk;

    // runs one test case: applies operands, pulses start, waits for
    // result_valid, checks product against expected value
    task run_case(input [31:0] a, input [31:0] b);
        begin
            test_num = test_num + 1;
            expected = a * b;   // independent reference computation

            multiplicand_bits_in = a;
            multiplier_bits_in   = b;

            @(posedge clk);
            start = 1'b1;
            @(posedge clk);
            start = 1'b0;

            // wait for result_valid, with a generous timeout so a
            // stuck/broken pipeline doesn't hang the simulation forever
            fork : wait_or_timeout
                begin
                    wait (result_valid == 1'b1);
                    disable wait_or_timeout;
                end
                begin
                    repeat (200) @(posedge clk);
                    $display("TEST %0d: TIMEOUT waiting for result_valid (a=%0d, b=%0d)",
                              test_num, a, b);
                    errors = errors + 1;
                    disable wait_or_timeout;
                end
            join

            if (result_valid) begin
                if (product !== expected) begin
                    $display("TEST %0d: FAIL  a=%0d b=%0d  expected=%0d got=%0d",
                              test_num, a, b, expected, product);
                    errors = errors + 1;
                end else begin
                    $display("TEST %0d: PASS  a=%0d b=%0d  product=%0d",
                              test_num, a, b, product);
                end
            end

            // let result_valid's one-cycle pulse pass before next case
            @(posedge clk);
        end
    endtask

    initial begin
        clk   = 1'b0;
        rst_n = 1'b0;
        start = 1'b0;
        multiplicand_bits_in = 32'd0;
        multiplier_bits_in   = 32'd0;
        errors    = 0;
        test_num  = 0;

        // hold reset for a few cycles
        repeat (3) @(posedge clk);
        rst_n = 1'b1;
        @(posedge clk);

        // --- test cases ---
        run_case(32'd0,          32'd0);           // zero x zero
        run_case(32'd1,          32'd1);            // identity
        run_case(32'd2,          32'd3);            // small, hand-checkable: 6
        run_case(32'd15,         32'd15);           // 225
        run_case(32'hFFFFFFFF,   32'd1);            // max x 1
        run_case(32'hFFFFFFFF,   32'hFFFFFFFF);     // max x max, checks 64-bit width
        run_case(32'h0000FFFF,   32'h0000FFFF);     // mid-range
        run_case(32'd123456,     32'd7890);         // arbitrary pseudo-random pair

        if (errors == 0)
            $display("ALL %0d TESTS PASSED", test_num);
        else
            $display("%0d OF %0d TESTS FAILED", errors, test_num);

        $finish;
    end

    // safety timeout so a hung simulation doesn't run forever
    initial begin
        #100000;
        $display("GLOBAL TIMEOUT - simulation did not finish in time");
        $finish;
    end

endmodule

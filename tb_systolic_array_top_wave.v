// ---------------------------------------------------------------
// Module      : tb_systolic_array_top_wave
// Description : Testbench wrapper for waveform generation.
//               Emits a VCD file for the 32-bit systolic array test.
// ---------------------------------------------------------------
`timescale 1ns/1ps

module tb_systolic_array_top_wave;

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
            expected = a * b;

            multiplicand_bits_in = a;
            multiplier_bits_in   = b;

            @(posedge clk);
            start = 1'b1;
            @(posedge clk);
            start = 1'b0;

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

            @(posedge clk);
        end
    endtask

    initial begin
        $dumpfile("waveform.vcd");
        $dumpvars(0, tb_systolic_array_top_wave);

        clk   = 1'b0;
        rst_n = 1'b0;
        start = 1'b0;
        multiplicand_bits_in = 32'd0;
        multiplier_bits_in   = 32'd0;
        errors    = 0;
        test_num  = 0;

        repeat (3) @(posedge clk);
        rst_n = 1'b1;
        @(posedge clk);

        run_case(32'd0,          32'd0);
        run_case(32'd1,          32'd1);
        run_case(32'd2,          32'd3);
        run_case(32'd15,         32'd15);
        run_case(32'hFFFFFFFF,   32'd1);
        run_case(32'hFFFFFFFF,   32'hFFFFFFFF);
        run_case(32'h0000FFFF,   32'h0000FFFF);
        run_case(32'd123456,     32'd7890);

        if (errors == 0)
            $display("ALL %0d TESTS PASSED", test_num);
        else
            $display("%0d OF %0d TESTS FAILED", errors, test_num);

        $finish;
    end

    initial begin
        #100000;
        $display("GLOBAL TIMEOUT - simulation did not finish in time");
        $finish;
    end

endmodule

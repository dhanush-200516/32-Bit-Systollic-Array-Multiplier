# 32-Bit Systolic Array Multiplier

**Author:** Dhanush Irukuvajula
**Email:** irukuvajuladhanush@gmail.com
**License:** MIT — see [LICENSE](LICENSE)

Feel free to reach out if you have questions, suggestions, or want to collaborate.

A 32x32 systolic array multiplier written in Verilog HDL, simulated and verified with Icarus Verilog / GTKWave.

## What it does

Multiplies two 32-bit unsigned operands using a systolic array of 32x32 processing elements (PEs), producing a 64-bit product. Each PE performs a single-bit multiply-accumulate every clock edge and forwards operand bits to its neighbours. The array is a 63-stage-deep pipeline — data takes up to 63 clock edges to reach the far diagonal exits.

Each diagonal's exit carries an unweighted partial sum, so the top-level wrapper (`systolic_array_top.v`) left-shifts each diagonal's output by its diagonal index and sums all 63 before registering the final 64-bit product.

## Files

| File | Description |
|---|---|
| `processing_element.v` | Single PE — one-bit multiply-accumulate cell |
| `pe_array_32x32.v` | 32x32 array of PEs wired together |
| `systolic_array_top.v` | Top-level wrapper — shift-and-sum reduction, latency counter, `result_valid` handshake |
| `tb_systolic_array_top.v` | Testbench — applies known operand pairs, checks product against an independently computed expected value |
| `tb_systolic_array_top_wave.v` | Same testbench, configured to dump waveforms |
| `waveform.vcd` | Simulation waveform dump (viewable in GTKWave) |
| `32-Bit_SAM.png` | GTKWave screenshot of the simulation |

## Interface

```
input  clk, rst_n
input  start                        // pulse 1 cycle to begin a multiply
input  [31:0] multiplicand_bits_in  // hold stable until result_valid
input  [31:0] multiplier_bits_in    // hold stable until result_valid

output [63:0] product
output        result_valid          // pulses 1 cycle when product is valid
```

Latency: 63 cycles from `start` to `result_valid`.

## Running the simulation

Requires [Icarus Verilog](http://iverilog.icarus.com/) and (optionally) [GTKWave](http://gtkwave.sourceforge.net/) to view waveforms.

```bash
# compile
iverilog -o sim processing_element.v pe_array_32x32.v systolic_array_top.v tb_systolic_array_top.v

# run
vvp sim

# with waveform dump
iverilog -o tb_wave_tb processing_element.v pe_array_32x32.v systolic_array_top.v tb_systolic_array_top_wave.v
vvp tb_wave_tb
gtkwave waveform.vcd
```

## Test coverage

The testbench checks zero, identity, small hand-verifiable pairs, edge cases (`0xFFFFFFFF`), and one larger pseudo-random pair, comparing against a plain `a * b` computed independently in the testbench (not reusing any DUT logic).

## Status

Functionally verified in simulation — all testbench cases pass. The shift-and-sum reduction in `systolic_array_top.v` is a 63-operand combinational adder tree and is flagged as a likely timing bottleneck; not yet run through synthesis/STA.

## License

MIT — see [LICENSE](LICENSE).

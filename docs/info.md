## How it works

An 8-bit accumulator CPU with 18 instructions (load, add, subtract, logic,
shift, register moves, in/out, jumps, halt), three working registers and
zero/carry flags. The program counter addresses a 32-instruction ROM.
Four programs are built in and selected by ui_in[5:4] while reset is held:

- 00 Fibonacci: outputs 0, 1, 1, 2, 3, 5, 8, 13, 21, 34, 55, 89, ...
- 01 Collatz: reads a 4-bit input x (0 means 15), outputs the Collatz
  sequence (x/2 if even, 3x+1 if odd) and halts at 1.
- 02 Square: reads a 4-bit input x, outputs x*x and halts.
- 03 LFSR: reads a 4-bit seed x (0 means 0xA5) and outputs a Galois LFSR
  pseudo-random byte sequence (mask 0xB8).

uo_out is the CPU output register. The bidirectional pins show debug state:
uio[4:0] is the program counter, uio[6:5] is the latched program number and
uio[7] is the halted flag.

ui_in[1:0] selects execution speed (one instruction per clock, per 256,
per 65536, or per 2^24 clocks). With ui_in[2] high, the CPU runs in
single-step mode and executes one instruction on each rising edge of
ui_in[3].

## How to test

1. Set ui_in[5:4] to the program number, then pulse rst_n low and release
   it. The program number is latched during reset.
2. Set the 4-bit data input on ui_in[7:4] (used by the Collatz, Square and
   LFSR programs; note ui_in[5:4] become data bits after reset).
3. Watch uo_out. For a human-visible pace on the demo board, set
   ui_in[1:0] to 11 (slowest), or use single-step mode to walk the program
   counter on uio[4:0] instruction by instruction.
4. Collatz with input 6 outputs 6, 3, 10, 5, 16, 8, 4, 2, 1 and raises
   HALTED. Square with input 12 outputs 144 and raises HALTED.

## External hardware

None beyond the Tiny Tapeout demo board switches and LEDs (or any board
that can drive the inputs and read the outputs).

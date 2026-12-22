# SPDX-License-Identifier: Apache-2.0

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ClockCycles


async def reset_with_program(dut, prog, data):
    # Program select lives on ui_in[5:4] during reset; the 4-bit data
    # input on ui_in[7:4] is applied after reset is released.
    dut.ena.value = 1
    dut.uio_in.value = 0
    dut.ui_in.value = (prog << 4)
    dut.rst_n.value = 0
    await ClockCycles(dut.clk, 10)
    dut.rst_n.value = 1
    # Program is latched by now; ui_in[7:4] is purely the data input.
    dut.ui_in.value = (data << 4)


@cocotb.test()
async def test_fibonacci(dut):
    dut._log.info("Start Fibonacci test")
    clock = Clock(dut.clk, 10, unit="us")
    cocotb.start_soon(clock.start())

    await reset_with_program(dut, prog=0, data=0)

    seen = []
    for _ in range(400):
        await ClockCycles(dut.clk, 1)
        v = int(dut.uo_out.value)
        if not seen or seen[-1] != v:
            seen.append(v)
    dut._log.info(f"Fibonacci outputs seen: {seen}")
    for expected in (0, 1, 2, 3, 5, 8, 13, 21, 34, 55, 89):
        assert expected in seen, f"missing Fibonacci value {expected}"


@cocotb.test()
async def test_square(dut):
    dut._log.info("Start Square test")
    clock = Clock(dut.clk, 10, unit="us")
    cocotb.start_soon(clock.start())

    await reset_with_program(dut, prog=2, data=12)
    await ClockCycles(dut.clk, 400)
    assert int(dut.uo_out.value) == 144, f"expected 144, got {int(dut.uo_out.value)}"
    assert int(dut.uio_out.value) >> 7 == 1, "HALTED flag not set"

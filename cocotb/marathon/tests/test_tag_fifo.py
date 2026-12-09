import random
from collections import deque

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge, FallingEdge

DEPTH = 8


@cocotb.test()
async def random_push_pop(dut):
    cocotb.start_soon(Clock(dut.i_aclk, 20, unit="ns").start())
    dut.i_aresetn.value = 0
    dut.i_push.value = 0
    dut.i_pop.value = 0
    dut.i_ts.value = 0
    dut.i_tlast.value = 0
    for _ in range(3):
        await RisingEdge(dut.i_aclk)
    dut.i_aresetn.value = 1

    model = deque()
    rng = random.Random(1)
    seen_full = seen_empty = False

    for cycle in range(5000):
        await FallingEdge(dut.i_aclk)          # inputs change away from the clock edge
        # flags and head must match the model before this cycle's edge
        assert int(dut.o_empty.value) == (len(model) == 0), f"empty wrong at {cycle}"
        assert int(dut.o_full.value) == (len(model) == DEPTH), f"full wrong at {cycle}"
        seen_full |= len(model) == DEPTH
        seen_empty |= len(model) == 0
        if model:
            ts, tl = model[0]
            assert int(dut.o_ts.value) == ts, f"head ts wrong at {cycle}"
            assert int(dut.o_tlast.value) == tl, f"head tlast wrong at {cycle}"

        # bursty: long phases of mostly-push, then mostly-pop
        phase_push = (cycle // 200) % 2 == 0
        push = rng.random() < (0.8 if phase_push else 0.2)
        pop = rng.random() < (0.2 if phase_push else 0.8)
        push &= len(model) < DEPTH             # the producer honours full
        pop &= len(model) > 0                  # the consumer honours empty
        ts, tl = rng.getrandbits(32), rng.getrandbits(1)
        dut.i_push.value = int(push)
        dut.i_pop.value = int(pop)
        dut.i_ts.value = ts
        dut.i_tlast.value = tl
        if pop:
            model.popleft()
        if push:
            model.append((ts, tl))

    assert seen_full and seen_empty, "test never reached full and empty"

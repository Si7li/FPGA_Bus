# Multi-Master Communication Bus in VHDL

A shared on-chip bus with **2 masters**, a **round-robin arbiter**, an
**address decoder**, and **3 slaves** (2 RAMs + 1 GPIO peripheral),
verified with a self-checking testbench in ModelSim.

## 1. Architecture

```
      Master 0              Master 1
         |    req / gnt        |
         +-----> ARBITER <-----+          decides who owns the bus
         |                     |
         +------> MUX <--------+          connects the owner to the bus
                   |
     ========== SHARED BUS ==========     valid, we, addr, wdata / ready, rdata, err
                   |
            ADDRESS DECODER               picks one slave from addr(7:6)
         /         |          \
      RAM0        RAM1        GPIO            unmapped -> BUS ERROR
   0x00-0x3F   0x40-0x7F   0x80-0xBF          0xC0-0xFF
   0 wait      1 wait      2 waits
```

| File | Role |
|---|---|
| `src/bus_pkg.vhd` | Widths (8-bit address, 8-bit data), types, memory map, `addr_decode` |
| `src/bus_arbiter.vhd` | Round-robin arbiter: one owner at a time, fair turns |
| `src/bus_master.vhd` | Master FSM `IDLE -> REQUEST -> TRANSFER` |
| `src/bus_interconnect.vhd` | Master mux, address decoder, response mux, default (error) slave |
| `src/ram_slave.vhd` | 64-byte RAM, configurable wait states |
| `src/gpio_slave.vhd` | LED / switch / scratch / ID registers |
| `src/bus_system.vhd` | Top level that wires everything together |
| `tb/tb_bus_system.vhd` | Self-checking testbench (2 CPUs + test phases) |
| `sim/run.do` | Compile + load + waves + run (the one to use) |

## 2. Memory map

| Address | Slave | Wait states | Content |
|---|---|---|---|
| 0x00 - 0x3F | RAM0 | 0 | 64 bytes |
| 0x40 - 0x7F | RAM1 | 1 | 64 bytes |
| 0x80 | GPIO | 2 | LED register (R/W), drives the `leds` pins |
| 0x81 | GPIO | 2 | SWITCH register (read only) |
| 0x82 | GPIO | 2 | SCRATCH register (R/W) |
| 0x83 | GPIO | 2 | ID register (read only) = 0xB5 |
| 0xC0 - 0xFF | none | - | Bus error |

## 3. Bus protocol (one transfer)

```
clk      _|‾|_|‾|_|‾|_|‾|_|‾|_|‾|_
req      __/‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾\____    1. master asks for the bus
gnt      ______/‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾\__    2. arbiter grants it
valid    __________/‾‾‾‾‾‾‾‾\_____    3. master drives addr/data
addr     ==========X  0x45  X=====
sel      __________/‾‾‾‾‾‾‾‾\_____    4. decoder selects the slave
ready    ______________/‾‾‾\______    5. slave answers (after wait states)
done     __________________/‾‾‾\__    6. master releases the bus
```

1. The master raises **req**.
2. The arbiter answers with **gnt**. Only one master is granted at a time.
3. The master raises **valid** with **addr**, **we**, and **wdata**.
4. The decoder raises **sel** of the addressed slave.
5. After its wait states, the slave raises **ready** for one clock (with
   **rdata** on a read). For an unmapped address, the default slave answers
   with **err**.
6. The master captures the result, drops **valid** and **req**, and pulses
   **done**.

The owner keeps the bus until its transfer finishes (no interruption). Then
the arbiter gives the bus to the *next* requesting master, so two busy masters
alternate: M0, M1, M0, M1...

## 4. How to run

**In the ModelSim GUI:**

1. `File > Change Directory...` and choose the `sim/` folder.
2. In the Transcript window type:
   ```
   do run.do
   ```
3. The design compiles, the waveform opens with all signals grouped, the
   simulation runs, and the Transcript ends with **TEST PASSED**.

**From a terminal:**
```
cd sim
vsim -do run.do          # GUI
vsim -c -do "do compile.do; vsim work.tb_bus_system; run -all; quit -f"   # text only
```

## 5. Test phases (visible as the yellow `phase` signal)

| Time | Phase | What happens | What to point at in the waves |
|---|---|---|---|
| 85 ns | `M0_ALONE` | M0 writes 0x11, 0x22 to RAM0 and reads them back | req, gnt, valid, ready handshake; RAM0 answers in 1 clock |
| 365 ns | `M1_ALONE` | M1 writes / reads RAM1 | `ready RAM1` comes 1 clock later (1 wait state) |
| 685 ns | `CONTENTION` | Both masters send 8 transfers at the same time | `bus owner` toggles 0,1,0,1: round-robin arbitration |
| 1465 ns | `M0_SEND_MSG` | M0 writes "HELLO" (48 45 4C 4C 4F) into RAM1 | `wdata` on the shared bus |
| 1855 ns | `M1_READ_MSG` | M1 reads the message back | `rdata` = 48 45 4C 4C 4F, Transcript shows `M1 received the message "HELLO"` |
| 2245 ns | `SLOW_GPIO` | M0 writes the LEDs, M1 reads the switches | `leds` changes to 01011010 then 10100101; GPIO takes 3 clocks (2 wait states) |
| 2725 ns | `BUS_ERROR` | Accesses to 0xC0 and 0xFF | `selected slave = 3`, `err` goes high; next accesses still work |
| 2955 ns | `FINISHED` | Result printed | Transcript: **TEST PASSED** |

## 6. Suggested video plan (about 5 minutes)

1. **Introduction (30 s):** explain what a bus is, then show the architecture
   diagram (section 1) and the memory map.
2. **Code tour (1.5 min):** open `bus_arbiter.vhd` (the round-robin loop),
   `bus_master.vhd` (the 3-state FSM), `bus_interconnect.vhd` (mux + decoder +
   error slave), then `bus_system.vhd` to show how the parts connect.
3. **Run (15 s):** `do run.do`, then show the compile with no errors.
4. **Waveform (2 min):** zoom into each phase using the table above. The best
   moments are:
   - one single transfer in `M0_ALONE` (explain the 6 handshake steps),
   - `CONTENTION` (both `req` high, `gnt` alternating),
   - `SLOW_GPIO` (wait states, LEDs changing),
   - `BUS_ERROR` (`err` going high).
5. **Transcript (30 s):** scroll through the messages: "HELLO" received,
   bus errors detected, **TEST PASSED**.

Tips: to zoom into a time range, right-click the time axis and choose
*Zoom Range*, or select a region with the middle mouse button. To see a
memory's contents, open `View > Memory List` and double-click
`/tb_bus_system/dut/u_ram1/mem`, then look at word 32 (0x20, which is bus address 0x60)
to show "HELLO" stored in the RAM.

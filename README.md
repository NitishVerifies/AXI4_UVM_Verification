# AXI4-Lite UVM-Style Verification Environment

![Status](https://img.shields.io/badge/status-passing-brightgreen)
![Simulator](https://img.shields.io/badge/simulator-iverilog-blue)
![Language](https://img.shields.io/badge/language-SystemVerilog-orange)
![License](https://img.shields.io/badge/license-MIT-lightgrey)

A complete **AXI4-Lite protocol verification environment** built in
SystemVerilog using UVM-style architecture, fully compatible with the
open-source **iverilog** simulator.

---

## Table of Contents
1. [Project Overview](#project-overview)
2. [Architecture](#architecture)
3. [Directory Structure](#directory-structure)
4. [UVM Concepts Implemented](#uvm-concepts-implemented)
5. [AXI4-Lite Protocol Summary](#axi4-lite-protocol-summary)
6. [Signal Reference](#signal-reference)
7. [Test Cases](#test-cases)
8. [How to Run](#how-to-run)
9. [Waveform Viewing](#waveform-viewing)
10. [Challenges & Solutions](#challenges--solutions)
11. [Results](#results)

---

## Project Overview

This project verifies a synthesizable **AXI4-Lite Slave RAM** (256 × 32-bit,
1 KB) using a structured testbench that mirrors UVM methodology without
requiring a commercial UVM library. It was designed to run on **iverilog**
(free, open-source) while preserving UVM concepts like sequencer, driver,
monitor, scoreboard, and coverage.

### Goals
- Verify all five AXI4-Lite channels: AW, W, B, AR, R
- Verify byte-strobe (partial write) behaviour
- Detect data mismatches via a self-checking scoreboard
- Run 6 directed and random test cases automatically
- View waveforms in GTKWave

---

## Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                      axi4_tb_top.sv                         │
│                                                             │
│  ┌──────────┐   req_q[]   ┌──────────┐                     │
│  │ Sequence │ ──put()───▶ │  Driver  │──▶ AXI4-Lite Bus    │
│  │  Tasks   │ ◀──get()─── │  Tasks   │                     │
│  └──────────┘   rsp_q[]   └──────────┘        │            │
│                                                │            │
│  ┌──────────┐   ana_q[]   ┌──────────┐        │            │
│  │Scoreboard│ ◀──put()─── │ Monitor  │◀───────┘            │
│  │  Tasks   │             │  Tasks   │                     │
│  └──────────┘             └──────────┘                     │
│        │                                                    │
│  ┌──────────┐                                              │
│  │ Coverage │  (write/read counters)                       │
│  └──────────┘                                              │
│                                                             │
│                    axi4_if (interface)                      │
│                         │                                   │
│              ┌──────────▼──────────┐                       │
│              │  axi4_slave_ram.sv  │  ← DUT                │
│              │  256×32 RAM + FSMs  │                       │
│              └─────────────────────┘                       │
└─────────────────────────────────────────────────────────────┘
```

### Data Flow

```
Sequence ──▶ req_q (FIFO) ──▶ Driver ──▶ DUT pins
                                 │
                              rsp_q (FIFO) ──▶ Sequence (unblocks)

Monitor (passive) ──▶ ana_q (FIFO) ──▶ Scoreboard ──▶ PASS/FAIL
                                              │
                                          Coverage counters
```

---

## Directory Structure

```
AXI4_UVM_Verification/
│
├── rtl/
│   └── axi4_slave_ram.sv      # DUT: AXI4-Lite slave with 256×32 RAM
│
├── tb/
│   ├── axi4_interface.sv      # AXI4-Lite SystemVerilog interface
│   ├── axi4_pkg.sv            # Transaction item class (axi4_seq_item)
│   └── axi4_tb_top.sv         # Top-level TB: driver, monitor,
│                              #   scoreboard, sequences — all as tasks
│
├── sim/
│   ├── Makefile               # Build system (iverilog + questa/vcs/xcelium)
│   └── out/                   # Generated: .vvp binary + .vcd waveform
│
└── README.md
```

---

## UVM Concepts Implemented

| UVM Concept | How Implemented Here | File |
|-------------|---------------------|------|
| `uvm_seq_item` | `axi4_seq_item` class (data only) | `axi4_pkg.sv` |
| Sequencer | `req_q / rsp_q` FIFO arrays + tasks | `axi4_tb_top.sv` |
| Driver | `driver_run()`, `do_write()`, `do_read()` tasks | `axi4_tb_top.sv` |
| Monitor | `monitor_writes()`, `monitor_reads()` tasks | `axi4_tb_top.sv` |
| Analysis port | `ana_q[]` FIFO array | `axi4_tb_top.sv` |
| Scoreboard | `scoreboard_run()`, reference model `sb_mem[]` | `axi4_tb_top.sv` |
| Coverage | `cov_wr`, `cov_rd` counters + report | `axi4_tb_top.sv` |
| Sequence | `seq_write()`, `seq_read()`, `seq_send()` tasks | `axi4_tb_top.sv` |
| Test | `test_write()`, `test_rw()`, etc. tasks | `axi4_tb_top.sv` |
| Phase system | `build → fork(run) → report` in `initial` | `axi4_tb_top.sv` |

### Why No Real UVM Library?

iverilog does **not** support:
- `mailbox` (no built-in IPC)
- Task calls through class handles (`obj.my_task()`)
- `rand` / `constraint` blocks
- `covergroup` / `coverpoint`
- Parameterised classes

**Solution:** All blocking communication uses plain flat FIFO arrays
(`req_q`, `rsp_q`, `ana_q`) with integer head/tail/count pointers.
All logic lives in module-level `automatic` tasks which iverilog
can elaborate correctly.

---

## AXI4-Lite Protocol Summary

AXI4-Lite uses five independent handshake channels:

```
Master ──AWADDR/AWVALID──▶ Slave          (Write Address)
Slave  ──AWREADY─────────▶ Master

Master ──WDATA/WSTRB/WVALID──▶ Slave      (Write Data)
Slave  ──WREADY──────────────▶ Master

Slave  ──BRESP/BVALID────▶ Master          (Write Response)
Master ──BREADY──────────▶ Slave

Master ──ARADDR/ARVALID──▶ Slave           (Read Address)
Slave  ──ARREADY─────────▶ Master

Slave  ──RDATA/RRESP/RVALID──▶ Master      (Read Data)
Master ──RREADY──────────────▶ Slave
```

Handshake rule: **transfer occurs when both VALID and READY are HIGH
on the same rising clock edge.**

---

## Signal Reference

### Write Address Channel (AW)
| Signal | Width | Description |
|--------|-------|-------------|
| `awaddr` | 32 | Target write address (word-aligned) |
| `awprot` | 3 | Protection level (ignored by slave) |
| `awvalid` | 1 | Master: address is valid |
| `awready` | 1 | Slave: ready to accept address |

### Write Data Channel (W)
| Signal | Width | Description |
|--------|-------|-------------|
| `wdata` | 32 | Data to write |
| `wstrb` | 4 | Byte-enable strobes (1 bit per byte) |
| `wvalid` | 1 | Master: data is valid |
| `wready` | 1 | Slave: ready to accept data |

### Write Response Channel (B)
| Signal | Width | Description |
|--------|-------|-------------|
| `bresp` | 2 | `00`=OKAY, `10`=SLVERR |
| `bvalid` | 1 | Slave: response is valid |
| `bready` | 1 | Master: ready to accept response |

### Read Address Channel (AR)
| Signal | Width | Description |
|--------|-------|-------------|
| `araddr` | 32 | Target read address |
| `arprot` | 3 | Protection level (ignored) |
| `arvalid` | 1 | Master: address is valid |
| `arready` | 1 | Slave: ready to accept address |

### Read Data Channel (R)
| Signal | Width | Description |
|--------|-------|-------------|
| `rdata` | 32 | Data read from slave |
| `rresp` | 2 | `00`=OKAY, `10`=SLVERR |
| `rvalid` | 1 | Slave: data is valid |
| `rready` | 1 | Master: ready to accept data |

---

## Test Cases

| Test | Description | Transactions |
|------|-------------|-------------|
| `axi4_write_test` | Sequential writes to 8 word-aligned addresses | 8 writes |
| `axi4_read_test` | Reads from 8 addresses (checks zero after reset) | 8 reads |
| `axi4_rw_test` | Write then read-back, checks data integrity | 8 W + 8 R |
| `axi4_stress_test` | Random mix of reads and writes | 32 random |
| `axi4_error_test` | Out-of-range address (slave wraps via modulo) | 1 W + 1 R |
| `axi4_wr_rd_chk_test` | Byte-strobe partial write, checks merged result | 2 W + 1 R |

### Strobe Test Detail
```
Write 0x00 ← 0xDEAD_BEEF  strb=4'hF  (all bytes)
Write 0x00 ← 0xCAFE_0000  strb=4'hC  (upper 2 bytes only)
Read  0x00 → expect 0xCAFE_BEEF      (merged result)
```

---

## How to Run

### Prerequisites
```bash
sudo apt install iverilog gtkwave
```

### Single test
```bash
cd sim
make sim TEST=axi4_write_test
make sim TEST=axi4_read_test
make sim TEST=axi4_rw_test
make sim TEST=axi4_stress_test
make sim TEST=axi4_error_test
make sim TEST=axi4_wr_rd_chk_test
```

### All tests with summary
```bash
cd sim
make all_tests
```

### Expected output
```
[TEST] axi4_write_test start
[DRV]  WRITE addr=0x00000000 data=0x92153524 resp=0
[SB]   PASS WRITE addr=0x00000000 data=0x92153524
...
========================================
[SB] PASS=8  FAIL=0
[SB] *** TEST PASSED ***
========================================
[COV] writes=8  reads=0

======================================================
  ALL TESTS DONE:  PASS=6  FAIL=0
======================================================
```

### Clean
```bash
make clean
```

---

## Waveform Viewing

```bash
# Run a test first, then:
make waves TEST=axi4_rw_test

# Or open directly:
gtkwave sim/out/axi4_tb_top.vcd &
```

In GTKWave:
1. Expand `axi4_tb_top` → `bus` in the SST panel
2. Select all AXI signals → **Append**
3. Press **Ctrl+Shift+F** to zoom fit the full simulation

---

## Challenges & Solutions

| Challenge | Solution |
|-----------|----------|
| iverilog has no `mailbox` | Hand-rolled FIFO using fixed arrays + `wait(cnt>0)` |
| iverilog can't call tasks through class handles | Moved all blocking logic to module-level `automatic` tasks |
| iverilog rejects `rand`/`constraint` | Manual randomisation using `$urandom` / `$urandom_range` |
| iverilog rejects `covergroup` | Replaced with simple integer counters |
| `%` operator inside array index fails | Pre-computed indices in combinational `always @(*)` block |
| VCD written to wrong directory | `vvp` invoked with `cd $(OUT_DIR)` so VCD lands in `out/` |
| Clocking blocks unsupported | Removed — plain `@(posedge aclk)` used throughout |

---

## Results

All 6 test cases pass with **0 failures**:

```
PASS  axi4_write_test      —  8 writes verified
PASS  axi4_read_test       —  8 reads verified
PASS  axi4_rw_test         —  8 write-read pairs verified
PASS  axi4_stress_test     — 32 random transactions verified
PASS  axi4_error_test      —  out-of-range address handled
PASS  axi4_wr_rd_chk_test  —  byte-strobe merge verified
```

# 32-Bit Registered ALU — Complete RTL-to-GDSII Flow (SKY130A)

A parameterized, 2-stage pipelined 32-bit Arithmetic Logic Unit (ALU) designed in Verilog, verified with a self-checking SystemVerilog testbench, and taken through a complete open-source ASIC physical design flow (RTL-to-GDSII) using **Yosys** and **OpenLane** on the **SKY130A** PDK.

---

## Architecture & Features

- **Data Width:** Parameterized (`WIDTH = 32`)
- **Pipeline:** 2-stage registered architecture (registered inputs + registered outputs) with synchronous active-low reset (`rst_n`)
- **Supported Operations (11 RV32I-compatible opcodes):**
  - Arithmetic: `ADD`, `SUB`
  - Logical: `AND`, `OR`, `XOR`, `NOR`
  - Shift: `SLL` (Logical Left), `SRL` (Logical Right), `SRA` (Arithmetic Right)
  - Comparison: `SLT` (Signed), `SLTU` (Unsigned)
- **Status Flags:** `zero`, `carry`, `overflow` (signed), `negative`

---

## Functional Verification

- **Testbench:** Self-checking SystemVerilog testbench (`tb/alu_32bit_tb.sv`) with a golden reference model
- **Coverage:** 14 directed corner cases (signed overflow, carry-out, zero, sign-extended shifts, signed vs. unsigned comparisons) + 100 randomized vectors across all opcodes
- **Result:** `PASS = 114 | FAIL = 0` using Icarus Verilog (`iverilog -g2012`)

---

## Physical Design & Signoff Metrics (SKY130A)

Executed end-to-end Synthesis, Floorplanning, Placement, CTS, Routing, STA, DRC, LVS, and Antenna checks via **OpenLane v1.1.1**.

| Metric | Value | Status |
|---|---|---|
| **Process Technology** | SKY130A (130 nm) | — |
| **Target Clock Frequency** | `100 MHz` (`10.0 ns` period) | Timing Met |
| **WNS / TNS** | `0.0 ns` / `0.0 ns` | 0 Setup & Hold Violations |
| **Die Area** | `0.0335 mm²` | — |
| **Core Area** | `27,629 µm²` | 45% Utilization |
| **Total Wire Length** | `41,274 µm` | Routed Cleanly |
| **Magic & KLayout DRC** | `0 violations` | Clean |
| **LVS (Netgen)** | `1519 / 1519 nets matched` | LVS Clean |
| **Antenna Check** | `0 pin / 0 net violations` | Clean |

### Final GDSII Layout
*(Add your layout screenshot at `docs/alu_gds.png`)*
![32-Bit ALU GDSII Layout](docs/alu_gds.png)

---

## Repository Structure

```text
alu_32bit/
├── rtl/
│   └── alu_32bit.v          # Synthesizable 32-bit registered ALU RTL
├── tb/
│   └── alu_32bit_tb.sv      # Self-checking SystemVerilog testbench
├── constraints/
│   └── alu_32bit.sdc        # Timing constraints (100 MHz)
├── docs/
│   └── alu_gds.png          # Final GDSII layout screenshot
├── config.json              # OpenLane physical design configuration
└── README.md
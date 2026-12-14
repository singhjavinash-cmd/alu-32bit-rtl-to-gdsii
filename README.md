# 32-Bit ALU — RTL-to-GDSII ASIC Physical Design Flow (SKY130A)

End-to-end RTL-to-GDSII ASIC implementation of a registered 32-bit Arithmetic Logic Unit (ALU) targeting the **SkyWater 130 nm (`sky130A` / `sky130_fd_sc_hd`)** open-source PDK using **OpenLane (Yosys, OpenROAD, OpenSTA, Magic, Netgen, KLayout)**.

## Architecture & Verification
- **Datapath:** 32-bit registered inputs (`a_in`, `b_in`, `alu_ctrl`) and outputs (`result`, `zero`, `carry`, `overflow`, `negative`) with active-low synchronous reset (`rst_n`).
- **11 Operations:** `ADD`, `SUB`, `AND`, `OR`, `XOR`, `NOR`, `SLL`, `SRL`, `SRA`, `SLT`, `SLTU`.
- **Timing-Optimized Zero Flag (`run4`):** Replaced the synthesized 7-stage serial `or4` cascade with an explicit **balanced 3-level nibble reduction tree** (`or4` -> `or4` -> `nor2`) and parallel `SUB` equality check (`a_reg == b_reg`), reducing worst-case `SS` setup violation by **89.7%** (`-2.32 ns` -> `-0.24 ns`).
- **Functional Verification:** Self-checking SystemVerilog testbench (`tb/alu_32bit_tb.sv`) verified with Icarus Verilog (**114 / 114 PASS, 0 FAIL**).

## Final Routed GDSII Layout (`SKY130A`)
![32-bit ALU SKY130A GDSII Layout](docs/alu_gds.png)

## Iterative Physical Design & PPA Optimization (`run1` -> `run4`)
All runs were signed off against the exact same **`10.0 ns` (100 MHz)** signoff constraint (`constraints/alu_32bit.sdc`) with multi-corner parasitic extraction (`min`, `nom`, `max` RCX).

| Metric | `run1` (Baseline `AREA 0`) | `run2` (`DELAY 4` + 5ns PnR) | `run3` (`DELAY 4` + 4ns PnR) | **`run4` (Zero-Tree + Ant Fix)** |
| :--- | :--- | :--- | :--- | :--- |
| **SS Setup WNS (`max-RCX`)** | `-2.32 ns` | `-0.96 ns` | `-0.88 ns` | **`-0.24 ns`** |
| **SS Setup WNS (`min-RCX`)** | — | — | — | **`+0.03 ns` (MET)** |
| **Worst-Case $F_{max}$ (`SS`, 100°C)** | `81.2 MHz` | `91.2 MHz` | `91.9 MHz` | ****97.7 MHz**** *(+20.3%)* |
| **Die Area** | `0.0335 mm²` | `0.0448 mm²` | `0.0448 mm²` | `0.0465 mm²` |
| **Standard Cells** | `1,306` | `1,525` | `1,525` | `1,602` |
| **Total Wirelength / Vias** | `41.27 mm` / `10,763` | `57.49 mm` / `13,176` | `57.34 mm` / `13,144` | `61.57 mm` / `13,887` |
| **Typical Power (`TT`, 25°C)** | `1.33 mW` | `1.47 mW` | `1.47 mW` | `1.57 mW` |
| **Magic DRC / KLayout DRC** | `0 / 0` | `0 / 0` | `0 / 0` | **`0 / 0`** |
| **LVS / Antenna Violations** | `0 / 0` | `0 / 0` | `0 / 2` *(net ant)* | **`0 / 0`** |

## Final Physical Signoff Summary (`run4`)
- **All-Corner Timing Closure:** **100% clean across `TT` / `FF` / `SS` at `95 MHz`** (and **`100 MHz` closed** on `TT`, `FF`, and `SS min-RCX`), with **0 hold violations** across all corners (`+0.15 ns` min-RCX / `+0.16 ns` max-RCX).
- **Physical Verification:** **0 Magic DRC**, **0 KLayout DRC**, **LVS Clean (`1,804 / 1,804` nets matched)**, **0 Pin / 0 Net Antenna violations** (`GRT_REPAIR_ANTENNAS: true`, `GRT_ANT_ITERS: 10`).

### Multi-Corner STA & Power (`run4` @ `10.0 ns` Signoff SDC)

| PVT Corner | Setup Slack (`nom-RCX`) | Hold Slack (`nom-RCX`) | $F_{max}$ | Total Power | Leakage |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Typical (`TT`, 25°C, 1.80V)** | `+4.86 ns` (MET) | `+0.39 ns` (MET) | **194.6 MHz** | `1.57 mW` | `10.9 nW` |
| **Fastest (`FF`, -40°C, 1.95V)** | `+6.27 ns` (MET) | `+0.16 ns` (MET) | **268.1 MHz** | `1.81 mW` | `17.3 nW` |
| **Slowest (`SS`, 100°C, 1.60V)** | `-0.10 ns` (VIOLATED) (`-0.24 ns` max-RCX) | `+1.03 ns` (MET) | **97.7 MHz** | `1.25 mW` | `10.0 µW` |

## Repository Structure
```text
├── rtl/alu_32bit.v              # 32-bit registered ALU RTL (balanced zero-flag tree)
├── tb/alu_32bit_tb.sv           # Self-checking SystemVerilog testbench (114/114 PASS)
├── constraints/
│   ├── alu_32bit.sdc            # 100 MHz (10.0 ns) signoff timing constraints
│   └── alu_32bit_pnr.sdc        # Over-constrained 4.5 ns PnR optimization constraints
├── config.json                  # OpenLane SKY130A flow configuration (run4)
└── docs/alu_gds.png             # Final routed GDSII layout view
```

## Quick Reproduction
```bash
# 1. RTL Simulation
mkdir -p build
iverilog -g2012 -Wall -o build/alu_sim rtl/alu_32bit.v tb/alu_32bit_tb.sv
vvp build/alu_sim

# 2. OpenLane RTL-to-GDSII Flow (Docker)
docker run --rm -it \
  -v "$(pwd):/work" \
  -v "$HOME/.volare:/root/.volare" \
  -w /work \
  efabless/openlane:latest \
  flow.tcl -design /work -tag run4 -overwrite
```

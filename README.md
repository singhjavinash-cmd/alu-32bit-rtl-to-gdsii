# 32-Bit Registered ALU — Complete RTL-to-GDSII ASIC Flow (SKY130A)

End-to-end ASIC implementation of a 2-stage registered 32-bit RV32I-style ALU from Verilog RTL and SystemVerilog verification to a DRC-clean, LVS-clean, antenna-clean GDSII layout using **OpenLane** and the **SkyWater 130nm (`sky130_fd_sc_hd`) PDK**.

![32-Bit ALU Final GDSII Layout](docs/alu_gds.png)

## Architecture & RTL Highlights
- **2-Stage Registered Boundary:** Input operands (`a_in`, `b_in`, `alu_ctrl`) and outputs (`result`, `zero`, `carry`, `overflow`, `negative`) are registered on `posedge clk` with active-low synchronous reset (`rst_n`), isolating internal ALU timing to clean Reg-to-Reg paths.
- **11 Operations:** `ADD`, `SUB`, `AND`, `OR`, `XOR`, `NOR`, `SLL`, `SRL`, `SRA`, `SLT` (signed), `SLTU` (unsigned).
- **Synthesis-Friendly RTL:** Default assignments in combinational logic guarantee zero inferred latches; Yosys automatically merges duplicate `result[31]` and `negative` registers (`104` RTL FFs -> `103` mapped `dfxtp_2` FFs).
- **Functional Verification:** `114 / 114` test cases passed (`PASS = 114 | FAIL = 0`) using Icarus Verilog (`iverilog -g2012 -Wall`) against a self-checking SystemVerilog testbench (`tb/alu_32bit_tb.sv`).

## 7-Stage Physical Design Flow Summary (`run1`)

| Stage | Tool(s) | Verified Signoff Metrics |
|---|---|---|
| **1. Logic Synthesis** | Yosys + ABC | `1,688` generic -> `1,306` SKY130A cells (`103` DFFs, `0` latches); Pre-layout area: `12,505.74 µm²` |
| **2. Floorplan & PDN** | OpenROAD | Die: `177.745 × 188.465 µm` (`33,499 µm²` / `0.0335 mm²`); Core: `27,629 µm²` (`45%` target util); `61` rows, `122` endcaps, `378` tapcells |
| **3. Placement** | RePLAce + OpenDP | Global overflow: `0.0992`; `1,318` instances resized; Detailed max displacement: `0.0 µm`; HPWL: `33,798.4 µm`; `0` slew/cap/fanout DRVs |
| **4. Clock Tree Synthesis** | TritonCTS | `103` sinks, `9` clock buffers, max depth `3` levels; Physical skew: `50 ps` (`0.27 ns` setup skew incl. uncertainty/CRPR); `0` hold violations; Post-CTS area: `12,942 µm²` (`47%` util) |
| **5. Routing** | FastRoute + TritonRoute | Global route overflow: `0 / 0 / 0` (`27.40%` track usage); Total wirelength: `41,274 µm` (`met1`: `18,247 µm`, `met2`: `18,119 µm`, `met3`: `3,190 µm`, `met4`: `1,715 µm`, `met5`: `0 µm`); Total vias: `10,763` |
| **6. Signoff STA & Power** | OpenRCX + OpenSTA | Target `10 ns` (`100 MHz`): **TT** `+3.85 ns` setup (`Fmax = 162.6 MHz`), `1.33 mW`; **FF** `+5.91 ns` setup, `1.54 mW`; **SS (max RCX)** `-2.32 ns` (`Fmax = 81.2 MHz`), `1.06 mW`; **Hold:** `+0.29` to `+0.31 ns` (All corners MET) |
| **7. Physical Signoff** | Magic, KLayout, Netgen | Magic DRC: `0`; KLayout DRC: `0`; Netgen LVS: `0` errors; Pin & Net Antenna violations: `0`; Final GDSII: `4.24 MB` |

## Multi-Corner Signoff STA & Power Breakdown (`10 ns` Target Clock)

| PVT Corner | Setup Slack (`nom RCX`) | Hold Slack | Effective `Fmax` | Total Power | Leakage Power |
|---|---|---|---|---|---|
| **Typical (`TT`, 25°C, 1.8V)** | `+3.85 ns` (MET) | `+0.30 ns` (MET) | **`162.6 MHz`** | `1.33 mW` | `9.05 nW` |
| **Fastest (`FF`, -40°C, 1.95V)** | `+5.91 ns` (MET) | `+0.29 ns` (MET) | `> 200 MHz` | `1.54 mW` | `12.9 nW` |
| **Slowest (`SS`, 100°C, 1.6V)** | `-2.23 ns` (`-2.32 ns` max RCX) | `+0.31 ns` (MET) | **`81.2 MHz`** | `1.06 mW` | `8.59 µW` |

## Repository Structure
```text
├── rtl/alu_32bit.v          # 32-bit registered ALU RTL
├── tb/alu_32bit_tb.sv       # Self-checking SystemVerilog testbench (114/114 PASS)
├── config.json              # OpenLane SKY130A flow configuration
└── docs/alu_gds.png         # Final routed GDSII layout view
```

## Quick Reproduction
```bash
# 1. RTL Simulation
mkdir -p build
iverilog -g2012 -Wall -o build/alu_sim rtl/alu_32bit.v tb/alu_32bit_tb.sv
vvp build/alu_sim

# 2. OpenLane RTL-to-GDSII Flow (inside OpenLane Docker)
flow.tcl -design . -tag run1
```

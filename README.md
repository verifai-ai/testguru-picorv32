# ⚡ testguru-picorv32 (2.0+ GHz)
#### A heavily optimized, high-frequency fork of Claire Wolf's famous [picorv32](https://github.com/YosysHQ/picorv32) RISC-V core, achieving **2.0+ GHz $F_{max}$**.

[TestGuru](https://testguru.ai) is a tireless hardware coding agent from [VerifAI Inc](https://www.verifai.ai) that works autonomously and with humans to solve complex problems in ChipDesign and Verification.

Go from Spec to RTL, Spec-to-UVM test plans, testbench generation, run simulations autonomously, root-cause debugging, close coverage, run physical design and execute entire chip design workflows autonomously.

Connect with us: https://www.verifai.ai email: hello@verifai.ai

# How TestGuru Achieved 2.0 GHz (500 ps Clock Period) on picorv32:

TestGuru closed timing on the 32-bit RISC-V core (**Picorv32**) at **2.00 GHz** (**500.00 ps** clock period, with **100 ps** I/O budget) in the **ASAP7 7.5T (7nm predictive)** technology.

* **Signoff Setup Slack (WNS / TNS):** **`+23.28 ps`** / **`0.00 ps`** (equivalent to an effective $f_{\text{max}}$ of **2.098 GHz** / **476.72 ps** min cycle time)
* **Signoff Hold Slack (WNS / TNS):** **`+15.98 ps`** / **`0.00 ps`**
* **Physical Implementation:** **10,554** instances, **1,440 µm²** standard-cell area (**47%** core utilization), **0 DRC violations**, **0 antenna violations**, **0 electrical DRV violations**
* **Formal Verification:** **100% equivalence match** (1,616/1,616 `$equiv` cells proven in Yosys) between pre-PnR and post-routed netlists; **100% byte-for-byte gate-level simulation match**.


### ⚡ testguru-picorv32 (2.0+ GHz)

[![License: ISC](https://img.shields.io/badge/License-ISC-blue.svg)](LICENSE)
[![Toolchain: OpenROAD](https://img.shields.io/badge/Flow-OpenROAD-orange.svg)](https://theopenroadproject.org/)
[![Synthesis: Yosys](https://img.shields.io/badge/Synthesis-Yosys-red.svg)](https://yosyshq.net/yosys/)
[![Sim: Verilator](https://img.shields.io/badge/Simulation-Verilator-green.svg)](https://www.veripool.org/verilator/)
[![Target: 2.0GHz](https://img.shields.io/badge/Timing-Fmax%20%3E%202.0GHz-brightgreen.svg)]()

A heavily optimized, high-frequency fork of Claire Wolf's famous [PicoRV32](https://github.com/YosysHQ/picorv32) RISC-V core, achieving **2.0+ GHz $F_{max}$**.

# PicoRV32 @ 2.0 GHz (500 ps) — TestGuru Project Structure

This document summarizes the directories created in this repository to package, reproduce, and publish the **PicoRV32 @ 2.0 GHz (500 ps clock period)** implementation using the ASAP7 7.5T predictive PDK (OpenROAD + Yosys flow).

---

## 1. `openroad_2ghz/` (Full Reproducible Flow)
A self-contained flow directory designed to regenerate the post-routed 2.0 GHz design cleanly from RTL:
* **`run_flow.sh`**: Single orchestrator script supporting full and staged runs (`prep`, `synth`, `pnr`, `signoff`, `equiv`).
* **`scripts/`**: Complete tool scripts (Yosys Kogge-Stone + SLVT synthesis, OpenROAD placement, CTS with useful skew, routing, RCX, signoff STA, and formal equivalence checking).
* **`rtl/`**: Symlinked/copied RTL source (`picorv32.v`).
* **`logs/`**: Reference logs from synthesis, PnR, and verification.
* **`work/`**: Working scratch output directory for generated artifacts.
* **`README.md`**: Step-by-step instructions, flow stages, and configurable environment variables (`ASAP7_PDK`, `OPENROAD`, `YOSYS`, etc.).

---

## 2. `openroad_2ghz_db/` (Signoff Deliverables Database)
A clean pre-packaged deliverable bundle containing the signoff physical database, netlists, and reports:
* **`picorv32_routed.odb` / `.def`**: Complete placed & routed physical database (1440 µm² area, 47% core utilization, 0 DRC violations).
* **`picorv32_routed.spef`**: Extracted parasitics from OpenROAD RCX.
* **`picorv32_routed.v`**: Post-route structural Verilog netlist.
* **`picorv32_netlist.v`**: Pre-PnR synthesized gate-level netlist.
* **`picorv32.sdc`**: Signoff constraints (500 ps clock period, 100 ps I/O delays).
* **`logs/`**: Signoff STA and formal verification logs (+23.28 ps setup slack, +15.98 ps hold slack).
* **`summary.2ghz.md`**: Detailed closure documentation and signoff metrics.
* **`README.md`**: Manifest and verification steps.

---
The `verification_coverage_suite` directory is a comprehensive functional and code coverage verification environment designed to drive, measure, and analyze coverage 
on the PicoRV32 RISC-V processor core across various architectural parameter configurations.

---

## 3. `verification_coverage_suite` (Coverage closure regressions)

```
verification_coverage_suite/
├── coverage_wrapper.cpp         # C++ Verilator testbench wrapper/driver
├── run_coverage.sh              # Top-level automation script for building, running, and reporting
├── README.md                    # Quickstart guide and overview
├── hex_tests/                   # Firmware hex binaries (82 tests)
├── directed_sv/                 # Directed SystemVerilog / Verilog testbenches (119 tests)
└── reports/                     # Generated coverage databases, rankings, and annotated source
    ├── merged_coverage.dat      # Aggregated binary coverage database
    ├── coverage.info            # LCOV/info coverage format
    ├── coverage_rank.txt        # Test ranking by marginal coverage contribution
    ├── coverage_summary.txt     # Functional area breakdown and summary
    └── annotated/
        └── picorv32.v           # Line-by-line hit-annotated Verilog source
```


## 4. `scripts/asap7_2ghz/` (Standalone Flow & Analysis Scripts)
Modular scripts for each stage of the 2 GHz flow:
* **`synth.ys`**: Yosys synthesis script using Kogge-Stone fast adders and SLVT library mapping.
* **`pnr_2ghz.tcl`**: OpenROAD script (placement, CTS with useful skew, hold buffering, detailed routing, and RCX).
* **`verify_signoff.tcl`**: Standalone signoff STA using the extracted `.spef`.
* **`equiv_pnr.ys`**: Yosys formal equivalence check (pre-PnR vs post-route netlist).
* **`sta_corners.tcl`**: Multi-corner timing analysis script.
* **`prep_libs.sh`**: Library unpacker script.
* **`view_gui.tcl`**: OpenROAD GUI visualization helper.


---

## 5. Formal Reachability & Coverage (`scripts/sby_cover/`)

The `scripts/sby_cover/` directory contains a formal verification suite built on **SymbiYosys (Sby)** and SMT solving (Yices / smtbmc). It targets reachability and corner-case coverage closure for internal branches, multiplexer expressions, and state-machine transitions in `picorv32.v` that are difficult or impractical to trigger via dynamic Verilator/Icarus simulation alone.

### Directory Contents & Workflow

* **`gen.py`**:
  * Generator script that non-destructively instruments the core for formal verification.
  * Reads `picorv32.v`, inserts the cover properties from `covers.vh` immediately before the internal `// Formal Verification` marker, and writes out `build/picorv32_fv.v`.
  * Preserves original RTL source unmodified while preparing an instrumented build for formal exploration.

* **`covers.vh`**:
  * SystemVerilog cover property definitions (`cover(...)`) tagged with exact `picorv32.v` source line numbers.
  * Covers obscure corner cases including:
    * **Memory look-ahead**: Unrequested second-word fetches, prefetch high-word reuse (`L412_*`).
    * **RVC decoder edge cases**: Reserved fields, immediate sign bits, boundary register indices (`L938_*`, `L971_*`, `L984_*`, `L1020_*`, `L1028_*`).
    * **CSR counter aliases**: 32-bit and 64-bit `rdtime` / `rdtimeh` instructions (`L1112_*`, `L1114_*`).
    * **Register file access**: Accessing register `x0` across dual-port and single-port configurations (`L1384_*`, `L1393_*`).
    * **Interrupt handling**: Trap/IRQ entry without Q-registers, compressed `waitirq` handling (`L1578_*`, `L1584_*`).
    * **Exceptions & traps**: `ebreak` and illegal instructions with IRQ active, masked, or disabled; PCPI timeouts (`L1637_*`, `L1640_*`, `L1651_*`).
    * **Two-cycle ALU & compare**: Multicycle execution wait states (`L1778_*`, `L1827_*`).
    * **Misaligned memory accesses**: Instruction and data misalignment bus-error IRQs vs trap handling (`L1957_*`, `L1970_*`, `L1972_*`, `L1998_*`).

* **`cov_top.v`**:
  * Formal top-level harness instantiating `picorv32` with parameterized feature flags (`RVC`, `IRQ`, `QREGS`, `DUAL`, `PCPI`, `MUL`, `DIV`, `ILL`, `MIS`, `TWOCMP`, `TWOALU`).
  * Drives a single-cycle synchronous reset deassertion (`resetn <= 1`), leaving all external inputs (`mem_ready`, `mem_rdata`, `irq`, `pcpi_*`) unconstrained so the SMT solver can synthesize arbitrary stimulus sequences to reach target states.
  
* **`cover.sby`**:
  * SymbiYosys flow configuration run in `mode cover` with a bounded depth of 40 cycles using the `smtbmc yices` engine.
  * Defines 8 parameterized task profiles to guarantee full coverage across various architectural variants:
    * `full`: Full featured (RVC, IRQ, QREGS, DUAL, PCPI, MUL, DIV).
    * `nodual`: Single-port register file without Q-registers.
    * `norvc`: Baseline 32-bit ISA without compressed instructions.
    * `nopcpi`: Minimal core without PCPI coprocessor interface or hardware M/D.
    * `noirq`: Core with interrupts disabled.
    * `noillmis`: Core without illegal-instruction or misaligned-access traps.
    * `twocycle`: Two-cycle compare and two-cycle ALU enabled.
    * `twocmp`: Two-cycle compare only.
  
### Execution

```bash
cd scripts/sby_cover
python3 gen.py
sby -f -j 4 cover.sby
```
  
Successful runs generate witness traces (`trace*.vcd`, `trace*.yw`, and Verilog testbenches `trace*_tb.v`) under `cover_<task>/engine_0/` proving reachability of every designated cover point.

--- 
## 6 Prerequisites & Required Dependencies

To reproduce synthesis, place-and-route (PnR), signoff static timing analysis (STA), equivalence checking, and verification/simulation of the PicoRV32 2.0 GHz implementation, the following tools and libraries are required:

### 1. ASIC Implementation & Physical Design
* **OpenROAD** (v2.0+):
  * Required for floorplanning, placement, clock tree synthesis (CTS with useful skew), detailed routing, parasitic extraction (OpenRCX), and signoff STA.
  * Executable: `openroad` (e.g. `/home/sandeep/src/install/OpenROAD/bin/openroad`).
* **Yosys** (v0.30+ / OSS CAD Suite):
  * Required for gate-level synthesis, Kogge-Stone adder mapping, and formal equivalence verification (`equiv_pnr.ys`).
  * Architecture mapping files: Kogge-Stone fast adder module (`kogge-stone.v` from `yosys/choices/`).
  * Executable: `yosys` (e.g. `/home/sandeep/src/oss-cad-suite/bin/yosys`).

### 2. PDK & Standard Cell Libraries
* **ASAP7 7.5T Predictive PDK** (v1.x / OpenROAD ASAP7 PDK bundle):
  * Standard cell technology: 7nm FinFET Predictive Model, 7.5-track library.
  * Technology files: Technology LEF (`asap7_tech_1x.lef` or `asap7_tech_4x.lef`), cell LEF (`asap7sc7p5t_27_SL_1x.lef`, `asap7sc7p5t_27_L_1x.lef`, `asap7sc7p5t_27_R_1x.lef`).
  * Liberty timing models (.lib): Fast-Fast (`FF`), Typical-Typical (`TT`), and Slow-Slow (`SS`) corners for SLVT, LVT, and RVT cell flavours.
  * RC extraction rules: OpenRCX extraction models for ASAP7 routing layers.
  * Default path: `ASAP7_PDK` or local unpacked bundle (`asap7_2ghz/lib/`, `asap7_2ghz_corners/lib/`).

### 3. Simulation & Functional Verification
* **Verilator** (v4.x / v5.x):
  * Required for cycle-accurate C++ co-simulation, multi-configuration regression testing, and code/functional coverage collection (`--coverage`).
  * Executables: `verilator`, `verilator_coverage`.
* **Icarus Verilog (iverilog)** (v11+):
  * Required for RTL behavioral simulation, directed testbench verification, and VCD waveform generation.
  * Executables: `iverilog`, `vvp`.

### 4. Compilers & Toolchains
* **RISC-V GCC Toolchain (`riscv32-unknown-elf-*` or `riscv64-unknown-elf-*`)**:
  * Required for compiling directed assembly test programs (`.S`) and C firmware into test `.hex` image files (`rv32i` / `rv32imc` target).
* **C++ Compiler (`g++` / `clang++`)**:
  * C++14 or newer support required to compile Verilator testbench wrappers and harnesses (`dtb.sv`, `coverage_wrapper.cpp`).
* **Python 3 & GNU Make / Bash**:
  * Python 3.8+ with standard libraries for running flow drivers (`run_coverage.py`), coverage parsing, and signoff log extraction.
  * Standard GNU utilities (`make`, `bash`, `sed`, `awk`, `grep`).

### Environment Variables Quick Reference
```bash
export OPENROAD=<path>/OpenROAD/bin/openroad
export YOSYS=yosys
export ASAP7_PDK=<path>/OpenROAD/test/asap7
export KOGGE_STONE=<path>oss-cad-suite/share/yosys/choices/kogge-stone.v

```

---

---

# How TestGuru achieved 2.0+Ghz on PicoRV32

Achieving a 500 ps target cycle in a multicycle RISC-V CPU requires tackling the long arithmetic/branch evaluate paths (ALU carry chains, register operand forwarding, and comparator trees) while maintaining strict hold integrity and low clock skew. TestGuru achieved this through four coupled physical and synthesis techniques:

### A. Arithmetic Path Optimization via Kogge-Stone Fast Adders
* Standard logic synthesis infers ripple-carry or carry-lookahead adders with depth $O(N)$ or high fanout gates, causing the 32-bit ALU addition and comparison paths to exceed 600 ps.
* **Technique:** TestGuru mapped arithmetic add/subtract operations directly to a logarithmic **Kogge-Stone tree adder** (`kogge-stone.v` mapping via Yosys `-extra-map`).
* **Effect:** Reduced critical-path logic depth down to $\log_2(32) = 5$ prefix carry levels, realized predominantly in high-speed `MAJx2_ASAP7_75t_SL` (majority-gate carry generation) and complex AOI/OAI cells.

### B. Library Cell Selection & Threshold-Voltage Tuning
* **Flavor Allocation:** Leveraged ASAP7 Super-Low-Threshold Voltage (**SLVT**) standard cells for performance-critical logic:
  * **SLVT (`_SL`):** **96.30%** (10,164 instances) to maximize drive current $I_{\text{on}}$ and gate switching speed at low nominal supply voltage.
  * **LVT (`_L`):** **3.26%** (344 instances) for non-critical paths.
  * **RVT (`_R`):** **0.44%** (46 instances) for high-slack tie and control nets.
* **Cell Filtering:** Excluded high-resistance, weak drive fractional cells (`*x1p*`, `*xp*`), complex scan flops, and clock gates (`dont_use`) to force the mapper into low-delay, robust-slew drive cells (`BUFx4`, `BUFx8`, `DFFHQx4`).

### C. Synthesis Restructuring & Logic Retiming
* Yosys + ABC synthesis executed aggressive logic restructuring and delay-oriented mapping (`-D 250` target delay in ABC):
  ```tcl
  abc -liberty ... -D 250 -script +strash;ifraig;scorr;dc2;dretime;strash;&get,-n;&dch,-f;&nf,{D};&put;buffer,-c;upsize,{D};dnsize,{D};stime,-p
  ```
* Integrated `dretime` (delay-driven sequential retiming) and fractional delay-budgeted buffering/resizing (`&nf`, `upsize`, `dnsize`) to rebalance path delays between pipeline stages prior to physical design.
### D. Placement-Guided Useful Clock Skew Optimization
* In 500 ps signoff, traditional zero-skew CTS leads to negative setup slack on the critical ALU/comparator endpoints due to finite clock tree insertion delay.
* **TritonCTS Baseline:** Built a 4-level balanced H-tree using 189 SLVT clock buffers (`BUFx8`/`BUFx4`) driving 1,555 sequential sinks and 145 capacitance-balancing dummy loads (`clkload*`).
* **Algorithmic Useful Skew:** TestGuru developed an automated post-CTS useful skew insertion algorithm in OpenROAD:
  1. Identified flip-flop endpoints with tight setup slack ($< 28\text{ ps}$) whose downstream launch paths had abundant setup margin ($> 80\text{ ps}$).
  2. Inserted local capture-clock delay buffers (`BUFx4_ASAP7_75t_SL`, labeled `uskew*`) to borrow cycle time from non-critical downstream stages.
  3. Deployed **25 useful skew buffers** across **18 critical flip-flops** (11 single-buffer stages, 7 dual-buffer stages), improving post-CTS setup slack from **`+5.44 ps`** to **`+28.44 ps`**.
* **Hold Repair & Slew Shielding:** Concurrently repaired hold violations induced by skewed capture clocks using 39 targeted delay buffer insertions (`hold*`), securing **`+15.98 ps` signoff hold slack** after final parasitic extraction.

---

## 3. Timing Progression Across the Implementation Flow

| Flow Stage | Setup WNS | Hold WNS | Setup TNS | Hold TNS | Notes |
|---|---|---|---|---|---|
| **Post-Placement Repair** | `+0.36 ps` | — | `0.00 ps` | — | Ideal clock timing |
| **Post-CTS (raw)** | `-6.74 ps` | `+4.76 ps` | `-26.14 ps` | — | Clock tree latency & insertion skew introduced |
| **Post-CTS Repair** | `+5.44 ps` | `+8.01 ps` | `0.00 ps` | `0.00 ps` | Driver sizing and slew cleanup |
| **Post-Useful Skew** | `+28.44 ps` | `-5.07 ps` | `0.00 ps` | `-9.00 ps` | Clock borrowing on critical ALU flip-flops |
| **Post-Useful Skew + Hold Repair** | `+28.44 ps` | `+10.54 ps` | `0.00 ps` | `0.00 ps` | Hold buffers placed on short-path capture pins |
| **Post-Global Route (GRT)** | `+13.72 ps` | `+8.83 ps` | `0.00 ps` | `0.00 ps` | Incremental repair under estimated wire congestion |
| **Final Signoff (Detailed Route + OpenRCX SPEF)** | **`+23.28 ps`** | **`+15.98 ps`** | **`0.00 ps`** | **`0.00 ps`** | **Full 3D RC extraction (144k coupling caps, 0 violations)** |

---

## 4. Physical, Power, and Electrical Summary

* **Core Dimensions:** 55.67 µm × 55.35 µm (**3,081.56 µm²** core area, 205 cell rows)
* **Standard Cell Area:** **1,440 µm²** (**46.7%** core utilization)
* **Metal Layers & Routing:** Routed across layers `M2` through `M6` with **48,761 µm** total wirelength and **113,278** vias.
* **Power Consumption @ 2.0 GHz (FF Corner):**
  * **Total Power:** **26.6 mW**
  * **Internal:** 19.2 mW (72.3%)
  * **Switching:** 7.27 mW (27.3%)
  * **Leakage:** 0.112 mW (0.4%)
  * **Power by Category:** Combinational 12.4 mW (46.5%), Sequential 7.68 mW (28.8%), Clock 6.57 mW (24.7%)
* **Signoff Integrity:**
  * **DRC / Antenna:** 0 DRC violations, 0 antenna violations.
  * **Formal Verification:** Formally proven identical to pre-PnR RTL via Yosys SAT equivalence.

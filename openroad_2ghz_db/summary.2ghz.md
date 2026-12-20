# PicoRV32 @ 2.0 GHz (ASAP7 7.5T) — Final Design Summary

All metrics below are extracted directly from the delivered routed database and signoff logs under `asap7_2ghz/` (`picorv32_routed.def`, `picorv32_routed.v`, `picorv32.sdc`, `logs/synth.log`, `logs/pnr_2ghz.log`, `logs/verify_signoff.log`).

## 1. Headline Metrics

| Metric | Final Value | Details / Notes | Source |
|---|---|---|---|
| **Target Frequency / Period** | **2.00 GHz** / **500.00 ps** (`0.500 ns`) | `100 ps` input/output delay on all non-clock ports | `asap7_2ghz/picorv32.sdc:1-3` |
| **Effective Achieved fmax / Min Period** | **2.098 GHz** / **476.72 ps** | Computed from RCX SPEF signoff setup slack (`500 - 23.28 ps`); `2.056 GHz` (`486.28 ps`) with GRT parasitics | `asap7_2ghz/logs/verify_signoff.log:15` |
| **Signoff Setup Slack (WNS / TNS)** | **`+23.28 ps`** / **`0.00 ps`** | OpenRCX SPEF (`+13.72 ps` / `0.00 ps` with post-DR GRT parasitics) | `asap7_2ghz/logs/verify_signoff.log:15,17`, `asap7_2ghz/logs/pnr_2ghz.log:1250` |
| **Signoff Hold Slack (WNS / TNS)** | **`+15.98 ps`** / **`0.00 ps`** | OpenRCX SPEF (`+8.83 ps` / `0.00 ps` with post-DR GRT parasitics) | `asap7_2ghz/logs/verify_signoff.log:16,18`, `asap7_2ghz/logs/pnr_2ghz.log:1251` |
| **Total Instances (Routed)** | **10,554** | Across 63 unique cell masters (`10,481` pre-PnR after synthesis) | `asap7_2ghz/picorv32_routed.def`, `asap7_2ghz/logs/pnr_2ghz.log:19,833` |
| **Flip-Flops (Sequential Cells)** | **1,555** | 100% `DFFHQx4_ASAP7_75t_SL` (**0 latches**) | `asap7_2ghz/logs/synth.log:5507`, `asap7_2ghz/picorv32_routed.def` |
| **Clock Tree Buffers (Active)** | **214** | **189** TritonCTS H-tree buffers (`clkbuf*`) + **25** useful-skew buffers (`uskew*`); plus **145** CTS dummy balancing loads (`clkload*`, **359** total clock-network cells) | `asap7_2ghz/logs/pnr_2ghz.log:399,410,523`, `asap7_2ghz/picorv32_routed.def` |

---

## 2. Timing & Clock Network Details

| Parameter | Value | Source |
|---|---|---|
| **Clock Constraint** | `clk` = `500.00 ps` (`2.00 GHz`), `set_input_delay 100`, `set_output_delay 100` | `asap7_2ghz/picorv32.sdc:1-3` |
| **Signoff Setup WNS / TNS (RCX SPEF)** | **`+23.28 ps`** / **`0.00 ps`** (critical path: `_18546_/Q` -> `_18807_/D` via Kogge-Stone `MAJx2` chain) | `asap7_2ghz/logs/verify_signoff.log:15,17,21-117` |
| **Signoff Hold WNS / TNS (RCX SPEF)** | **`+15.98 ps`** / **`0.00 ps`** (critical path: `mem_rdata[31]` -> `_18938_/D`) | `asap7_2ghz/logs/verify_signoff.log:16,18,242` |
| **Post-DR Setup / Hold WNS (GRT Parasitics)** | **`+13.72 ps`** / **`+8.83 ps`** (`0.00 ps` setup & hold TNS) | `asap7_2ghz/logs/pnr_2ghz.log:1250-1253` |
| **Global Setup Clock Skew** | **`+40.29 ps`** (`126.98 ps` source latency `_17425_/CLK`, `86.18 ps` target latency `_18452_/CLK`, `-0.50 ps` CRPR) | `asap7_2ghz/logs/verify_signoff.log:254-259` |
| **Global Hold Clock Skew** | **`-38.44 ps`** (`88.00 ps` source latency `_17455_/CLK`, `125.94 ps` target latency `_18813_/CLK`, `-0.50 ps` CRPR) | `asap7_2ghz/logs/verify_signoff.log:261-266` |
| **TritonCTS H-Tree Topology** | **189** clock buffers (`17` `BUFx4_ASAP7_75t_SL` + `172` `BUFx8_ASAP7_75t_SL`), **168** leaf buffers, **4** tree levels (depth 3-4), **189** clock nets, `95.77 um` avg sink wirelength | `asap7_2ghz/logs/pnr_2ghz.log:399-409` |
| **Useful Clock Skew Insertion** | **25** `BUFx4_ASAP7_75t_SL` buffers (`uskew_cts_*`) across **18** setup-critical FF endpoints (11 x 1-buffer + 7 x 2-buffer stages) | `asap7_2ghz/logs/pnr_2ghz.log:505-523`, `asap7_2ghz/picorv32_routed.def` |
| **CTS Sinks & Dummy Loads** | **1,555** FF clock sinks + **145** dummy loads (`clkload*`: `58` `BUFx4_SL`, `51` `BUFx8_SL`, `36` `INV`/`CKINVDC`) = **1,700** total CTS sinks | `asap7_2ghz/logs/pnr_2ghz.log:363,406,410`, `asap7_2ghz/picorv32_routed.def` |

### Timing Progression Across Flow Stages (`asap7_2ghz/logs/pnr_2ghz.log`)

| Stage | Setup WNS | Hold WNS | Setup TNS | Hold TNS |
|---|---|---|---|---|
| Post-Placement Repair (ideal clock) | `+0.36 ps` | — | `0.00 ps` | — |
| Post-CTS (before repair) | `-6.74 ps` | `+4.76 ps` | `-26.14 ps` | — |
| Post-CTS Repair (`repair_timing`) | `+5.44 ps` | `+8.01 ps` | `0.00 ps` | `0.00 ps` |
| Post-Useful-Skew (before hold repair) | `+28.44 ps` | `-5.07 ps` | `0.00 ps` | `-9.00 ps` |
| Post-Useful-Skew + Hold Repair | `+28.44 ps` | `+10.54 ps` | `0.00 ps` | `0.00 ps` |
| Post-GRT Incremental Repair | `+13.72 ps` | `+8.83 ps` | `0.00 ps` | `0.00 ps` |
| **Final Signoff (Detailed Route + RCX SPEF)** | **`+23.28 ps`** | **`+15.98 ps`** | **`0.00 ps`** | **`0.00 ps`** |

---

## 3. Instance & Threshold-Voltage (VT) Breakdown

### By Functional Category (Final Routed Netlist / DEF: **10,554** instances)

| Category | Count | Share | Cell Details |
|---|---:|---:|---|
| **Synthesized Combinational Gates** | **8,148** | 77.20% | Top cells: `AO21x1_SL` (2,664), `OA21x2_SL` (1,403), `AND2x2_SL` (1,397), `AND3x1_SL` (398), `OR3x1_SL` (220), `INVx1_SL` (206), `OR2x2_SL` (198), `MAJx2_SL` (71) |
| **Flip-Flops (Sequential)** | **1,555** | 14.73% | `DFFHQx4_ASAP7_75t_SL` (`566.80 um^2` sequential area) |
| **Data-Path Timing / DRV Buffers & Clones** | **347** | 3.29% | `place*` (326), `rebuffer*` (15), `fanout*` (4), `clone*` (1), `max_cap*` (1) |
| **CTS H-Tree Clock Buffers (`clkbuf*`)** | **189** | 1.79% | `BUFx8_ASAP7_75t_SL` (172), `BUFx4_ASAP7_75t_SL` (17) |
| **CTS Dummy Balancing Loads (`clkload*`)** | **145** | 1.37% | Capacitance-balancing loads inserted by TritonCTS |
| **Tie Cells** | **106** | 1.00% | `TIELOx1_ASAP7_75t_SL` |
| **Hold-Repair Buffers (`hold*`)** | **39** | 0.37% | Inserted post-CTS (16), post-useful-skew (22), and post-GRT (1) |
| **Useful-Skew Clock Buffers (`uskew*`)** | **25** | 0.24% | `BUFx4_ASAP7_75t_SL` capture-clock delay cells |
| **Total Routed Instances** | **10,554** | **100.00%** | Pre-PnR Yosys synthesis count: **10,481** (`asap7_2ghz/logs/synth.log:5485`) |

### By VT Flavor (`asap7_2ghz/picorv32_routed.def`)

| VT Flavor | Count | Share |
|---|---:|---:|
| **SLVT (`_SL`)** | **10,164** | 96.30% |
| **LVT (`_L`)** | **344** | 3.26% |
| **RVT (`_R`)** | **46** | 0.44% |

---

## 4. Area, Floorplan, Routing, Power & Signoff Verification

| Category | Metric | Value | Source |
|---|---|---|---|
| **Floorplan & Area** | Die Dimensions / Area | `59.756 um x 59.756 um` = **`3,570.78 um^2`** | `asap7_2ghz/logs/pnr_2ghz.log:14` |
| | Core Dimensions / Area | `55.674 um x 55.350 um` = **`3,081.56 um^2`** (205 rows x 1,031 `asap7sc7p5t` sites) | `asap7_2ghz/logs/pnr_2ghz.log:13,15-16` |
| | Synthesized Cell Area | **`1,398.95 um^2`** (`566.80 um^2` / `40.52%` sequential; `45.4%` initial util) | `asap7_2ghz/logs/synth.log:5531-5532`, `asap7_2ghz/logs/pnr_2ghz.log:17-18` |
| | Final Routed Cell Area / Util | **`1,440 um^2`** (`1,439.78 um^2` movable area, **`47%`** [`46.7%`] core utilization) | `asap7_2ghz/logs/verify_signoff.log:279`, `asap7_2ghz/logs/pnr_2ghz.log:712-714` |
| **Connectivity** | Ports / Pins / Nets | **27** ports (**409** signal port bits; **411** DEF pins incl. `VDD`/`VSS`), **10,511** routed signal nets + **2** PG specialnets | `asap7_2ghz/logs/synth.log:5483-5484`, `asap7_2ghz/logs/pnr_2ghz.log:1288`, `asap7_2ghz/picorv32_routed.def` |
| **Routing (`M2-M6`)** | Total Routed Wirelength | **`48,761 um`** (`M2`: `17,584`, `M3`: `23,340`, `M4`: `7,062`, `M5`: `634`, `M6`: `139 um`) | `asap7_2ghz/logs/pnr_2ghz.log:1214-1224` |
| | Total Vias | **`113,278`** (`M1`: `37,270`, `M2`: `63,247`, `M3`: `11,738`, `M4`: `927`, `M5`: `96`) | `asap7_2ghz/logs/pnr_2ghz.log:1225-1240` |
| | RCX Extracted Parasitics | `101,073` R-segments, `101,073` grounded caps, `144,018` coupling caps | `asap7_2ghz/logs/pnr_2ghz.log:1288` |
| **Power @ 2.0 GHz** | **Total Power (FF NLDM)** | **`26.6 mW`** (`19.2 mW` internal [72.3%], `7.27 mW` switching [27.3%], `0.112 mW` leakage [0.4%]) | `asap7_2ghz/logs/verify_signoff.log:277-278` |
| | Power by Group | Combinational: **`12.4 mW`** (46.5%) · Sequential: **`7.68 mW`** (28.8%) · Clock: **`6.57 mW`** (24.7%) | `asap7_2ghz/logs/verify_signoff.log:271-273` |
| **Physical & Formal Signoff** | Detailed-Route DRC | **0 violations** | `asap7_2ghz/logs/pnr_2ghz.log:1182`, `asap7_2ghz/route_drc.rpt` |
| | Antenna & Electrical DRVs | **0** net/pin antenna violations; **0** slew, capacitance, or fanout violators | `asap7_2ghz/logs/verify_signoff.log:12-13,19-20` |
| | Formal Equivalence (Yosys) | **PASS** — **1,616 / 1,616** `$equiv` cells proven (**0** unproven), pre-PnR vs. routed netlist | `scripts/asap7_2ghz/equiv_pnr.ys`, `testguruws/sessions/20261216-090027-3485/scratch/equiv_pnr.log:29440-29442` |
| | Gate-Level Sim (`testbench_ez.v`) | **PASS** — routed gate-level output matches RTL output byte-for-byte (`testbench.v` not run since routed netlist targets standalone `picorv32` without `picorv32_axi`) | `testguruws/sessions/20261216-090027-3485/scratch/sim_gate.out` |

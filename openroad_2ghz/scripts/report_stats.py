#!/usr/bin/env python3
"""
report_stats.py: Extract and summarize design metrics for the PicoRV32 2 GHz ASAP7 flow.
Parses logs and reports from work/logs/ and work/.
"""

import sys
import os
import re

def parse_stats(work_dir="work"):
    logs_dir = os.path.join(work_dir, "logs")
    stats = {}

    # Target SDC period
    sdc_path = os.path.join("scripts", "picorv32.sdc")
    if not os.path.exists(sdc_path):
        sdc_path = os.path.join(work_dir, "picorv32.sdc")
    target_period = 500.0  # default ps
    if os.path.exists(sdc_path):
        with open(sdc_path, "r") as f:
            m = re.search(r"-period\s+([0-9.]+)", f.read())
            if m:
                target_period = float(m.group(1))
    stats["target_period_ps"] = target_period
    stats["target_freq_ghz"] = 1000.0 / target_period

    # 1. Signoff / PnR STA timing
    sta_log = os.path.join(logs_dir, "verify_signoff.log")
    if not os.path.exists(sta_log):
        sta_log = os.path.join(logs_dir, "pnr_2ghz.log")
    
    setup_wns = None
    hold_wns = None
    setup_tns = None
    hold_tns = None
    area_um2 = None
    util_pct = None

    if os.path.exists(sta_log):
        with open(sta_log, "r") as f:
            content = f.read()
            # Match worst slack max/min and tns max/min
            ws_max = re.findall(r"worst slack max\s+([-\d.]+)", content)
            ws_min = re.findall(r"worst slack min\s+([-\d.]+)", content)
            tns_max = re.findall(r"tns max\s+([-\d.]+)", content)
            tns_min = re.findall(r"tns min\s+([-\d.]+)", content)
            area_m = re.findall(r"Design area\s+([\d.]+)\s+um\^2\s+([\d.]+)%\s+utilization", content)

            if ws_max:
                setup_wns = float(ws_max[-1])
            if ws_min:
                hold_wns = float(ws_min[-1])
            if tns_max:
                setup_tns = float(tns_max[-1])
            if tns_min:
                hold_tns = float(tns_min[-1])
            if area_m:
                area_um2 = float(area_m[-1][0])
                util_pct = float(area_m[-1][1])

    stats["setup_wns_ps"] = setup_wns
    stats["hold_wns_ps"] = hold_wns
    stats["setup_tns_ps"] = setup_tns
    stats["hold_tns_ps"] = hold_tns
    stats["area_um2"] = area_um2
    stats["util_pct"] = util_pct

    if setup_wns is not None:
        effective_period_ps = target_period - setup_wns
        stats["effective_period_ps"] = effective_period_ps
        stats["achieved_freq_ghz"] = 1000.0 / effective_period_ps if effective_period_ps > 0 else 0.0
    else:
        stats["effective_period_ps"] = None
        stats["achieved_freq_ghz"] = None

    # 2. Cell count & instance breakdown
    synth_log = os.path.join(logs_dir, "synth.log")
    stats["synth_cells"] = None
    stats["sequential_cells"] = None
    stats["combinational_cells"] = None

    if os.path.exists(synth_log):
        with open(synth_log, "r") as f:
            text = f.read()
            # Look for mapped cell statistics block
            cell_matches = re.findall(r"^\s*(\d+)\s+(?:[\d\.E\+\-]+\s+)?cells", text, re.M)
            if cell_matches:
                stats["synth_cells"] = int(cell_matches[-1])
            dff_mapped = re.findall(r"mapped\s+(\d+)\s+.*cells to \\DFF", text)
            if dff_mapped:
                stats["sequential_cells"] = int(dff_mapped[-1])
            else:
                dff_matches = re.findall(r"(\d+)\s+DFFHQx4", text)
                if dff_matches:
                    stats["sequential_cells"] = int(dff_matches[-1])

    # Scanned instances in PnR
    pnr_log = os.path.join(logs_dir, "pnr_2ghz.log")
    stats["pnr_instances"] = None
    stats["drc_violations"] = 0
    stats["antenna_net_violations"] = 0
    stats["antenna_pin_violations"] = 0

    if os.path.exists(pnr_log):
        with open(pnr_log, "r") as f:
            pnr_text = f.read()
            inst_m = re.findall(r"#scanned instances\s+=\s+(\d+)", pnr_text)
            if inst_m:
                stats["pnr_instances"] = int(inst_m[-1])
            else:
                inst_m2 = re.findall(r"Number of instances:\s+(\d+)", pnr_text)
                if inst_m2:
                    stats["pnr_instances"] = int(inst_m2[-1])

            # Check DRC violations from detailed router log
            drc_m = re.findall(r"Number of violations\s+=\s+(\d+)", pnr_text)
            if drc_m:
                stats["drc_violations"] = int(drc_m[-1])

            # Check Antenna violations
            ant_net = re.findall(r"Found\s+(\d+)\s+net violations", pnr_text)
            if ant_net:
                stats["antenna_net_violations"] = int(ant_net[-1])
            ant_pin = re.findall(r"Found\s+(\d+)\s+pin violations", pnr_text)
            if ant_pin:
                stats["antenna_pin_violations"] = int(ant_pin[-1])

    # Check route_drc.rpt directly
    drc_rpt = os.path.join(work_dir, "route_drc.rpt")
    if os.path.exists(drc_rpt):
        with open(drc_rpt, "r") as f:
            drc_lines = [l.strip() for l in f if l.strip() and not l.startswith("#")]
            if drc_lines:
                stats["drc_violations"] = len(drc_lines)
            else:
                stats["drc_violations"] = 0

    # 3. Formal Equivalence
    equiv_log = os.path.join(logs_dir, "equiv_pnr.log")
    stats["equiv_status"] = "NOT RUN"
    stats["equiv_points"] = None
    if os.path.exists(equiv_log):
        with open(equiv_log, "r") as f:
            eq_text = f.read()
            if "Equivalence successfully proven!" in eq_text:
                eq_m = re.search(r"Found\s+(\d+)\s+\$equiv cells in equiv:\s+Of those cells (\d+) are proven and (\d+) are unproven", eq_text)
                if eq_m:
                    total_eq = eq_m.group(1)
                    stats["equiv_points"] = total_eq
                    stats["equiv_status"] = f"PASSED ({total_eq}/{total_eq} proven, 0 unproven)"
                else:
                    stats["equiv_status"] = "PASSED (100% Proven)"
            elif "unproven" in eq_text:
                stats["equiv_status"] = "FAILED (Unproven points present)"
            else:
                stats["equiv_status"] = "INCOMPLETE / UNKNOWN"

    return stats

def print_banner(title):
    print("=" * 72)
    print(f" {title}")
    print("=" * 72)

def main():
    work_dir = sys.argv[1] if len(sys.argv) > 1 else "work"
    stats = parse_stats(work_dir)

    print()
    print_banner("PicoRV32 2 GHz Flow - End-to-End Signoff & Design Statistics")
    print(f"  Target Clock Period           : {stats['target_period_ps']:.2f} ps ({stats['target_freq_ghz']:.2f} GHz)")
    
    if stats['achieved_freq_ghz'] is not None:
        achieved_str = f"{stats['achieved_freq_ghz']:.3f} GHz (Effective Period: {stats['effective_period_ps']:.2f} ps)"
    else:
        achieved_str = "N/A"
    print(f"  Achieved Clock Frequency      : {achieved_str}")
    print("-" * 72)
    
    setup_slack = f"{stats['setup_wns_ps']:+.2f} ps" if stats['setup_wns_ps'] is not None else "N/A"
    setup_verdict = "MET" if stats['setup_wns_ps'] is not None and stats['setup_wns_ps'] >= 0 else "VIOLATED"
    print(f"  Setup Worst Slack (WNS)       : {setup_slack:<16} [{setup_verdict}]")
    
    hold_slack = f"{stats['hold_wns_ps']:+.2f} ps" if stats['hold_wns_ps'] is not None else "N/A"
    hold_verdict = "MET" if stats['hold_wns_ps'] is not None and stats['hold_wns_ps'] >= 0 else "VIOLATED"
    print(f"  Hold Worst Slack (WNS)        : {hold_slack:<16} [{hold_verdict}]")

    setup_tns = f"{stats['setup_tns_ps']:.2f} ps" if stats['setup_tns_ps'] is not None else "N/A"
    print(f"  Setup Total Neg Slack (TNS)   : {setup_tns}")

    hold_tns = f"{stats['hold_tns_ps']:.2f} ps" if stats['hold_tns_ps'] is not None else "N/A"
    print(f"  Hold Total Neg Slack (TNS)    : {hold_tns}")
    print("-" * 72)

    inst_count = stats['pnr_instances'] or stats['synth_cells'] or "N/A"
    print(f"  Total Placed Instances        : {inst_count}")
    if stats['synth_cells'] is not None:
        print(f"  Synthesized Cells             : {stats['synth_cells']}")
    if stats['sequential_cells'] is not None:
        print(f"  Sequential Cells (Flip-Flops) : {stats['sequential_cells']}")
    if stats['area_um2'] is not None and stats['util_pct'] is not None:
        print(f"  Total Cell Area               : {stats['area_um2']:.1f} um^2 ({stats['util_pct']:.1f}% core utilization)")

    print("-" * 72)
    drc_status = f"{stats['drc_violations']} violations" + (" [CLEAN]" if stats['drc_violations'] == 0 else " [FAIL]")
    print(f"  Routing DRC Violations        : {drc_status}")
    
    ant_status = f"{stats['antenna_net_violations']} nets, {stats['antenna_pin_violations']} pins" + \
                 (" [CLEAN]" if (stats['antenna_net_violations'] + stats['antenna_pin_violations'] == 0) else " [FAIL]")
    print(f"  Antenna Violations            : {ant_status}")

    print(f"  Formal Equivalence (LEC)      : {stats['equiv_status']}")
    print("=" * 72)
    print()

if __name__ == "__main__":
    main()

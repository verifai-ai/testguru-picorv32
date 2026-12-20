#!/usr/bin/env python3
"""
Parse Verilator coverage .dat file and generate detailed coverage report.
"""

import re
import sys
from collections import defaultdict

def parse_coverage_line(line):
    """Parse a single coverage line from Verilator .dat file."""
    # Format uses ^A and ^B control characters as delimiters
    # C '^Af^B../picorv32.v^Al^B<LINE>^An^B<COL>^Apage^Bv_<TYPE>/picorv32^Ao^B<DESC>^Ah^BTOP.picorv32' <COUNT>
    match = re.match(r"C\s+'\x01f\x02\.\./picorv32\.v\x01l\x02(\d+)\x01n\x02\d+\x01page\x02v_(\w+)/picorv32\x01o\x02(.+?)\x01h\x02TOP\.picorv32'\s+(\d+)", line)
    if match:
        line_num = int(match.group(1))
        cov_type = match.group(2)  # line, branch, toggle, etc.
        description = match.group(3)
        hit_count = int(match.group(4))
        return {
            'line': line_num,
            'type': cov_type,
            'desc': description,
            'hits': hit_count,
            'covered': hit_count > 0
        }
    return None

def classify_by_area(line_num, desc):
    """Classify coverage point by functional area based on line number and description."""
    # Based on picorv32.v structure (approximated from coverage data)
    if 'irq_state' in desc or 'irq_' in desc:
        return 'Interrupt Logic'
    elif 'cpu_state' in desc:
        return 'CPU State Machine'
    elif 'dbg_' in desc or 'debug' in desc.lower():
        return 'Debug/Trace'
    elif 'mem_' in desc:
        return 'Memory Interface'
    elif 'pcpi_' in desc:
        return 'Co-Processor Interface'
    elif 'decode' in desc or 'instr' in desc:
        return 'Instruction Decode'
    elif 'alu' in desc or 'reg_op' in desc:
        return 'ALU/Register Operations'
    elif line_num < 500:
        return 'Module Setup/Parameters'
    elif 500 <= line_num < 800:
        return 'Register File/Decoder'
    elif 800 <= line_num < 1200:
        return 'Main ALU/Execution'
    elif 1200 <= line_num < 1400:
        return 'State Machine/Control'
    elif line_num >= 1400:
        return 'Memory/CSR Access'
    else:
        return 'Other'

def main():
    if len(sys.argv) > 1:
        dat_file = sys.argv[1]
    else:
        dat_file = 'logs/coverage_merged.dat'
    
    print("=" * 80)
    print("VERILATOR COVERAGE ANALYSIS - PicoRV32")
    print("=" * 80)
    print()
    
    # Parse all coverage points
    coverage_points = []
    with open(dat_file, 'r') as f:
        for line in f:
            if line.startswith('C '):
                point = parse_coverage_line(line)
                if point:
                    coverage_points.append(point)
    
    # Overall statistics
    total_points = len(coverage_points)
    covered_points = sum(1 for p in coverage_points if p['covered'])
    total_hits = sum(p['hits'] for p in coverage_points)
    
    print(f"Overall Coverage: {covered_points}/{total_points} points ({100*covered_points/total_points:.2f}%)")
    print(f"Total Hits: {total_hits:,}")
    print()
    
    # Coverage by type
    by_type = defaultdict(lambda: {'total': 0, 'covered': 0, 'hits': 0})
    for p in coverage_points:
        by_type[p['type']]['total'] += 1
        if p['covered']:
            by_type[p['type']]['covered'] += 1
        by_type[p['type']]['hits'] += p['hits']
    
    print("Coverage by Type:")
    print("-" * 80)
    print(f"{'Type':<20} {'Coverage':<20} {'Points':<15} {'Total Hits':<15}")
    print("-" * 80)
    for cov_type in sorted(by_type.keys()):
        stats = by_type[cov_type]
        pct = 100 * stats['covered'] / stats['total']
        print(f"{cov_type:<20} {pct:5.1f}% ({stats['covered']:4d}/{stats['total']:4d})  "
              f"{stats['total']:6d}         {stats['hits']:12,d}")
    print()
    
    # Coverage by functional area
    by_area = defaultdict(lambda: {'total': 0, 'covered': 0, 'hits': 0})
    for p in coverage_points:
        area = classify_by_area(p['line'], p['desc'])
        by_area[area]['total'] += 1
        if p['covered']:
            by_area[area]['covered'] += 1
        by_area[area]['hits'] += p['hits']
    
    print("Coverage by Functional Area:")
    print("-" * 80)
    print(f"{'Area':<30} {'Coverage':<20} {'Points':<15} {'Total Hits':<15}")
    print("-" * 80)
    for area in sorted(by_area.keys(), key=lambda x: by_area[x]['covered']/by_area[x]['total']):
        stats = by_area[area]
        pct = 100 * stats['covered'] / stats['total']
        marker = '⚠️ ' if pct < 50 else '✓ ' if pct == 100 else '  '
        print(f"{marker}{area:<28} {pct:5.1f}% ({stats['covered']:4d}/{stats['total']:4d})  "
              f"{stats['total']:6d}         {stats['hits']:12,d}")
    print()
    
    # Critical uncovered points
    uncovered = [p for p in coverage_points if not p['covered']]
    print(f"Critical Uncovered Points: {len(uncovered)} total")
    print("-" * 80)
    
    # Group uncovered by area and show key ones
    uncov_by_area = defaultdict(list)
    for p in uncovered:
        area = classify_by_area(p['line'], p['desc'])
        uncov_by_area[area].append(p)
    
    for area in sorted(uncov_by_area.keys(), key=lambda x: len(uncov_by_area[x]), reverse=True):
        points = uncov_by_area[area]
        print(f"\n{area}: {len(points)} uncovered points")
        # Show first 5 from each area
        for p in points[:5]:
            print(f"  Line {p['line']:4d} [{p['type']:8s}] {p['desc'][:60]}")
        if len(points) > 5:
            print(f"  ... and {len(points)-5} more")
    
    print()
    print("=" * 80)
    
    # Most exercised points
    top_exercised = sorted(coverage_points, key=lambda x: x['hits'], reverse=True)[:15]
    print("\nMost Exercised Coverage Points (top 15):")
    print("-" * 80)
    print(f"{'Line':<6} {'Type':<10} {'Hits':<15} {'Description':<45}")
    print("-" * 80)
    for p in top_exercised:
        area = classify_by_area(p['line'], p['desc'])
        desc_short = p['desc'][:40]
        print(f"{p['line']:<6} {p['type']:<10} {p['hits']:12,d}   {desc_short}")
    
    print()
    print("=" * 80)

if __name__ == '__main__':
    main()

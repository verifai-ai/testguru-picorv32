#!/usr/bin/env python3
"""
Analyze Verilator coverage data to identify gaps by functional area
"""
import sys
import re
from collections import defaultdict

# Define functional areas by line ranges in picorv32.v
FUNCTIONAL_AREAS = {
    'Register File': (72, 93),
    'Core Parameters': (94, 189),
    'Interrupt Logic': (289, 356),
    'Decoder Logic': (357, 650),
    'CPU State Machine': (651, 900),
    'ALU Operations': (901, 1200),
    'Memory Interface': (1201, 1500),
    'Trap Handling': (1501, 1700),
    'PCPI Interface': (1701, 1900),
    'Control Logic': (1901, 2204),
}

def parse_lcov(lcov_file):
    """Parse LCOV file to extract line coverage"""
    covered_lines = set()
    total_lines = set()
    
    with open(lcov_file, 'r') as f:
        for line in f:
            line = line.strip()
            if line.startswith('DA:'):
                # Format: DA:line_num,hit_count
                parts = line[3:].split(',')
                if len(parts) == 2:
                    line_num = int(parts[0])
                    hit_count = int(parts[1])
                    total_lines.add(line_num)
                    if hit_count > 0:
                        covered_lines.add(line_num)
    
    return covered_lines, total_lines

def analyze_by_functional_area(covered_lines, total_lines):
    """Break down coverage by functional area"""
    results = {}
    
    for area, (start, end) in FUNCTIONAL_AREAS.items():
        area_total = set(range(start, end + 1)) & total_lines
        area_covered = set(range(start, end + 1)) & covered_lines
        
        total_count = len(area_total)
        covered_count = len(area_covered)
        percentage = (covered_count / total_count * 100) if total_count > 0 else 0
        
        results[area] = {
            'covered': covered_count,
            'total': total_count,
            'percentage': percentage,
            'missing': total_count - covered_count
        }
    
    return results

def print_coverage_report(results, covered_lines, total_lines):
    """Print formatted coverage report"""
    print("\n" + "="*80)
    print("PICORV32 VERILATOR COVERAGE REPORT")
    print("="*80)
    
    # Overall coverage
    total_covered = len(covered_lines)
    total_instrumented = len(total_lines)
    overall_pct = (total_covered / total_instrumented * 100) if total_instrumented > 0 else 0
    
    print(f"\nOVERALL COVERAGE: {total_covered}/{total_instrumented} lines ({overall_pct:.1f}%)")
    print(f"Target: 80% (need {int(0.8 * total_instrumented - total_covered)} more lines)\n")
    
    # Sort by coverage percentage
    sorted_areas = sorted(results.items(), key=lambda x: x[1]['percentage'], reverse=True)
    
    print("\nCOVERAGE BY FUNCTIONAL AREA:")
    print("-" * 80)
    print(f"{'Functional Area':<25} {'Covered':>10} {'Total':>10} {'%':>8} {'Status':>10}")
    print("-" * 80)
    
    for area, data in sorted_areas:
        status = "✓" if data['percentage'] >= 80 else "✗"
        color = "GOOD" if data['percentage'] >= 80 else "GAP"
        print(f"{area:<25} {data['covered']:>10} {data['total']:>10} {data['percentage']:>7.1f}% {status:>10}")
    
    print("-" * 80)
    
    # Identify gaps
    print("\nTOP COVERAGE GAPS (areas needing improvement):")
    print("-" * 80)
    gaps = [(area, data) for area, data in sorted_areas if data['percentage'] < 80]
    
    for i, (area, data) in enumerate(gaps[:5], 1):
        print(f"{i}. {area}: {data['missing']} uncovered lines ({data['percentage']:.1f}%)")
    
    if not gaps:
        print("✓ All areas above 80% coverage!")
    
    print("\n" + "="*80)

if __name__ == '__main__':
    lcov_file = sys.argv[1] if len(sys.argv) > 1 else '/tmp/coverage.info'
    
    try:
        covered, total = parse_lcov(lcov_file)
        results = analyze_by_functional_area(covered, total)
        print_coverage_report(results, covered, total)
    except FileNotFoundError:
        print(f"Error: Coverage file '{lcov_file}' not found")
        sys.exit(1)

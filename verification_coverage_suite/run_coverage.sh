#!/bin/bash
set -e

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$DIR/.." && pwd)"

echo "========================================================"
echo "PicoRV32 Coverage Verification Suite"
echo "========================================================"

mkdir -p "$DIR/work"
mkdir -p "$DIR/reports"
cd "$DIR/work"

echo "[1/4] Building Verilator coverage model..."
WRAPPER="$DIR/scripts/coverage_wrapper.cpp"
if [ ! -f "$WRAPPER" ]; then
    WRAPPER="$DIR/coverage_wrapper.cpp"
fi

verilator --cc --coverage --trace \
    --top-module picorv32 \
    "$ROOT_DIR/picorv32.v" \
    --exe "$WRAPPER" \
    -CFLAGS "-std=c++14 -O2" \
    -GENABLE_MUL=1 \
    -GENABLE_FAST_MUL=1 \
    -GENABLE_DIV=1 \
    -GENABLE_IRQ=1 \
    -GENABLE_IRQ_QREGS=1 \
    -GENABLE_TRACE=1 \
    -GCOMPRESSED_ISA=1 \
    -GBARREL_SHIFTER=1 \
    -DENABLE_MUL=1 \
    -DENABLE_FAST_MUL=1 \
    -DENABLE_DIV=1 \
    -DENABLE_IRQ=1 \
    -DENABLE_IRQ_QREGS=1 \
    -DENABLE_TRACE=1 \
    -DCOMPRESSED_ISA=1 \
    -DBARREL_SHIFTER=1 \
    -Wno-UNOPTFLAT

make -C obj_dir -f Vpicorv32.mk Vpicorv32

echo "[2/4] Running simulation across hex test suite..."
HEX_COUNT=0
PASS_COUNT=0
for hex in "$DIR/hex_tests"/*.hex; do
    [ -f "$hex" ] || continue
    HEX_NAME="$(basename "$hex")"
    rm -f coverage.dat
    if ./obj_dir/Vpicorv32 "$hex" > /dev/null 2>&1; then
        if [ -f coverage.dat ]; then
            cp coverage.dat "cov_${HEX_NAME}.dat"
        fi
        PASS_COUNT=$((PASS_COUNT + 1))
    fi
    HEX_COUNT=$((HEX_COUNT + 1))
done

echo "Executed $HEX_COUNT tests ($PASS_COUNT passed)."

echo "[3/4] Merging Verilator coverage data..."
DAT_FILES=$(ls -1 cov_*.dat 2>/dev/null)
if [ -n "$DAT_FILES" ]; then
    verilator_coverage --write "$DIR/reports/merged_coverage.dat" cov_*.dat
    echo "Saved merged coverage to $DIR/reports/merged_coverage.dat"
fi

echo "[4/4] Generating coverage report and annotated source..."
verilator_coverage --rank "$DIR/reports/merged_coverage.dat" > "$DIR/reports/coverage_rank.txt"
verilator_coverage --annotate "$DIR/reports/annotated" "$DIR/reports/merged_coverage.dat"
verilator_coverage --write-info "$DIR/reports/coverage.info" "$DIR/reports/merged_coverage.dat"

if [ -f "$DIR/scripts/analyze_verilator_coverage.py" ]; then
    python3 "$DIR/scripts/analyze_verilator_coverage.py" "$DIR/reports/coverage.info" | tee "$DIR/reports/coverage_summary.txt"
fi

cat "$DIR/reports/coverage_rank.txt"
echo "========================================================"
echo "Done! Annotated coverage available in: $DIR/reports/annotated/"
echo "Summary report available in: $DIR/reports/coverage_summary.txt"
echo "========================================================"

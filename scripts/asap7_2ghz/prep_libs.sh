#!/usr/bin/env bash
# Uncompress the ASAP7 FF Liberty files (RVT/LVT/SLVT) into asap7_2ghz/lib.
# Run from the repo root: bash scripts/asap7_2ghz/prep_libs.sh
set -e
P=/home/sandeep/src/OpenROAD/test/asap7
mkdir -p asap7_2ghz/lib
for f in $P/asap7sc7p5t_{AO,INVBUF,OA,SEQ,SIMPLE}_{RVT,LVT,SLVT}_FF_nldm_*.lib*; do
  b=$(basename "$f")
  case "$f" in
    *.gz) gzip -dc "$f" > "asap7_2ghz/lib/${b%.gz}" ;;
    *)    cp "$f" "asap7_2ghz/lib/$b" ;;
  esac
done
ls asap7_2ghz/lib | wc -l

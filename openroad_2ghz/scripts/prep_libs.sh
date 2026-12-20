#!/usr/bin/env bash
# Unpack the ASAP7 FF Liberty files (RVT/LVT/SLVT) into openroad_2ghz/work/lib.
# usage: ASAP7_PDK=<dir with asap7 lef/lib> bash scripts/prep_libs.sh   (run from openroad_2ghz/)
set -e
P=${ASAP7_PDK:-/home/sandeep/src/OpenROAD/test/asap7}
mkdir -p work/lib
for f in $P/asap7sc7p5t_{AO,INVBUF,OA,SEQ,SIMPLE}_{RVT,LVT,SLVT}_FF_nldm_*.lib*; do
  b=$(basename "$f")
  case "$f" in
    *.gz) gzip -dc "$f" > "work/lib/${b%.gz}" ;;
    *)    cp "$f" "work/lib/$b" ;;
  esac
done
ls work/lib | wc -l

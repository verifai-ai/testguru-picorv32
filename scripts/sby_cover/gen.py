#!/usr/bin/env python3
"""Copy picorv32.v to build/picorv32_fv.v and insert covers.vh inside module picorv32.

picorv32.v is left untouched. The covers are inserted just before the
"// Formal Verification" comment of the core module.
"""
import os

here = os.path.dirname(os.path.abspath(__file__))
src = open(os.path.join(here, "..", "..", "picorv32.v")).read()
covers = open(os.path.join(here, "covers.vh")).read()
marker = "\t// Formal Verification\n"
assert src.count(marker) == 1, "marker not unique"
os.makedirs(os.path.join(here, "build"), exist_ok=True)
open(os.path.join(here, "build", "picorv32_fv.v"), "w").write(src.replace(marker, covers + "\n" + marker))
print("wrote build/picorv32_fv.v")

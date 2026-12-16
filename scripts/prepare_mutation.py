#!/usr/bin/env python3
"""Create one isolated mutant from the unmodified enhanced sources."""
from pathlib import Path
import argparse
import shutil

ROOT = Path(__file__).resolve().parents[1]
MUTATIONS = {
    "MUT01_SLT_UNSIGNED": (
        b"alu_result = $signed(rs1) < $signed(rs2) ? 32'd1 : 32'd0;",
        b"alu_result = (rs1 < rs2) ? 32'd1 : 32'd0;"),
    "MUT02_SRA_LOGICAL": (
        b"alu_result = $signed(rs1) >>> rs2[4:0];",
        b"alu_result = rs1 >> rs2[4:0];"),
}

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("mutation", choices=MUTATIONS)
    args = parser.parse_args()
    src = ROOT / "enhanced"
    dst = ROOT / "work" / args.mutation
    original = (src / "rtl/datapath.sv").read_bytes()
    if original != (ROOT / "baseline/rtl/datapath.sv").read_bytes():
        raise SystemExit("STOP: enhanced datapath differs from baseline")
    old, new = MUTATIONS[args.mutation]
    if original.count(old) != 1 or dst.exists():
        raise SystemExit("STOP: source mismatch or destination already exists")
    dst.mkdir(parents=True)
    for folder in ("rtl", "tb"):
        shutil.copytree(src / folder, dst / folder)
    for filename in ("Makefile", "files.f", "pkg.f"):
        shutil.copy2(src / filename, dst / filename)
    (dst / "rtl/datapath.sv").write_bytes(original.replace(old, new, 1))
    print(dst)

if __name__ == "__main__":
    main()

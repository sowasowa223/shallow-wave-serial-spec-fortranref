#!/usr/bin/env python3
"""Generate a Fortran module holding every GENERATED block of a component tests.md.

Usage: gen_expected.py <tests.md> <component>  > expected_<component>.f90

Tables `| q | i=1 | ... |` with rows `| j=K | ... |` (northernmost first) become
`real(dp), parameter :: <block>_<q>(nx, ny)`; lists `- `q` = [a, b]` become
`integer, parameter :: <block>_<q>(n)`. Values are copied verbatim from the
spec (CONVENTIONS §6: printed values are authoritative), never retyped by hand.
"""
import re
import sys


def parse_blocks(text):
    blocks = re.findall(r"<!-- BEGIN GENERATED: (\w+) -->(.*?)<!-- END GENERATED: \1 -->", text, re.S)
    out = []
    for name, body in blocks:
        lines = body.splitlines()
        k = 0
        while k < len(lines):
            line = lines[k].strip()
            m = re.match(r"^\|\s*(\w+)\s*\|\s*i=1\b", line)
            if m:
                var = m.group(1)
                rows = {}
                k += 2  # header + separator
                while k < len(lines) and lines[k].strip().startswith("| j="):
                    cells = [c.strip() for c in lines[k].strip().strip("|").split("|")]
                    rows[int(cells[0][2:])] = cells[1:]
                    k += 1
                ny = max(rows)
                nx = len(rows[1])
                vals = [rows[j][i] for j in range(1, ny + 1) for i in range(nx)]  # column-major
                out.append(("real", f"{name}_{var}", nx, ny, vals))
                continue
            m = re.match(r"^- `(\w+)` = \[(.*)\]$", line)
            if m:
                vals = [v.strip() for v in m.group(2).split(",")]
                out.append(("int", f"{name}_{m.group(1)}", len(vals), None, vals))
            k += 1
    return out


def real_literal(tok):
    return repr(float(tok)) + "_dp"


def main():
    path, comp = sys.argv[1], sys.argv[2]
    entries = parse_blocks(open(path, encoding="utf-8").read())
    print(f"! Generated from {path} by tests/gen_expected.py. Do not edit.")
    print(f"module expected_{comp}")
    print("  use, intrinsic :: iso_fortran_env, only: real64")
    print("  implicit none")
    print("  integer, parameter, private :: dp = real64")
    for kind, name, nx, ny, vals in entries:
        if kind == "int":
            print(f"  integer, parameter :: {name}({nx}) = [{', '.join(vals)}]")
        else:
            lits = [real_literal(v) for v in vals]
            print(f"  real(dp), parameter :: {name}({nx}, {ny}) = reshape([ &")
            for idx, lit in enumerate(lits):
                sep = ", &" if idx < len(lits) - 1 else " &"
                print(f"    {lit}{sep}")
            print(f"    ], [{nx}, {ny}])")
    print(f"end module expected_{comp}")


if __name__ == "__main__":
    main()

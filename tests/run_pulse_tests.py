#!/usr/bin/env python3
"""Run spec/problem/shallow_water/pulse/tests.md (pulse_l1 0.3.0) against ./pulse.

Each run happens in a fresh empty working directory. Expected values come from
spec/problem/shallow_water/pulse/golden/ (never edited here).
Exit status is nonzero if any test fails.
"""
import csv
import os
import re
import subprocess
import sys
import tempfile
from pathlib import Path

import numpy as np
import netCDF4
import yaml

ROOT = Path(__file__).resolve().parent.parent
EXE = ROOT / "pulse"
PULSE = ROOT / "spec/problem/shallow_water/pulse"
CASES = PULSE / "cases"
GOLDEN = PULSE / "golden"
PROFILE_DIR = ROOT / "spec/profile/dynamics/shallow_water"

IMPLEMENTED = ["centered2_euler"]  # the only profile of pulse §4
VARS = ["h", "u", "v", "s"]
ATOL = {"h": 1e-13, "u": 1e-14, "v": 1e-14, "s": 1e-20}
RTOL = 1e-10

results = []          # (name, ok, detail)
max_err = {}          # label -> max |q - r| against golden


def record(name, ok, detail=""):
    results.append((name, ok, detail))
    print(f"  {'PASS' if ok else 'FAIL'} {name}" + (f"  ({detail})" if detail else ""), flush=True)


def run(args, workdir):
    p = subprocess.run([str(EXE), *map(str, args)], cwd=workdir, capture_output=True, text=True)
    return p.returncode, p.stdout, p.stderr


def load(path):
    with netCDF4.Dataset(path) as d:
        return {k: np.array(d[k][:]) for k in ["time", "x", "y", *VARS]}


def matches(q, r, atol, rtol):
    return bool(np.all(np.abs(q - r) <= atol + rtol * np.abs(r)))


def compare_golden_cells(data, csv_path, label):
    """Compare every row (record, i, j) of a golden cell CSV; returns (ok, nrows)."""
    ok = True
    rows = list(csv.DictReader(open(csv_path)))
    err = 0.0
    for r in rows:
        n, i, j = int(r["record"]) - 1, int(r["i"]) - 1, int(r["j"]) - 1
        if data["time"][n] != float(r["time"]):
            ok = False
        for k in VARS:
            q, ref = data[k][n, j, i], float(r[k])
            err = max(err, abs(q - ref))
            if not abs(q - ref) <= ATOL[k] + RTOL * abs(ref):
                ok = False
    max_err[label] = err
    return ok, len(rows)


def compare_summary(data, csv_path, rtol, label):
    """Summaries match with the given rtol and each variable's atol (tests.md 0.3.0)."""
    ok = True
    worst = 0.0
    for r in csv.DictReader(open(csv_path)):
        n = int(r["record"]) - 1
        if data["time"][n] != float(r["time"]):
            ok = False
        for k in VARS:
            f = data[k][n]
            got = {"maxabs": float(np.max(np.abs(f))), "rms": float(np.sqrt(np.mean(f * f)))}
            for stat in ("maxabs", "rms"):
                ref = float(r[f"{stat}_{k}"])
                worst = max(worst, abs(got[stat] - ref) / (ATOL[k] + rtol * abs(ref)))
                if not abs(got[stat] - ref) <= ATOL[k] + rtol * abs(ref):
                    ok = False
    max_err[label] = worst
    return ok


def run_case(case, expect_records):
    """Run a case file in a fresh dir; return (ok, data, stderr, dir) with output loaded."""
    tmp = tempfile.mkdtemp(prefix="pulse_")
    code, _, err = run([case], tmp)
    out = re.search(r"output_path\s*=\s*'([^']*)'", case.read_text())
    out_path = Path(tmp) / (out.group(1) if out else "OUTPUT.nc")
    ok = code == 0 and err == "" and out_path.exists()
    data = load(out_path) if ok else None
    if ok and data["h"].shape[0] != expect_records:
        ok = False
    return ok, data, err, out_path


def finite(data):
    return all(np.all(np.isfinite(data[k])) for k in VARS)


# ---------------------------------------------------------------------------
def test_rest(p):
    ok, data, err, _ = run_case(CASES / f"rest_{p}.nml", 2)
    ok = ok and all(np.all(data[k] == 0.0) for k in VARS)
    record(f"p_rest_pass[{p}]", ok, err.strip())


def test_tiny(p):
    ok, data, err, _ = run_case(CASES / f"tiny_{p}.nml", 2)
    if ok:
        gok, n = compare_golden_cells(data, GOLDEN / f"tiny_{p}.csv", f"tiny_{p}")
        ok = gok and n == 2 * data["h"].shape[1] * data["h"].shape[2]
    record(f"p_tiny_pass[{p}]", ok, err.strip())


def test_mid(p):
    ok, data, err, _ = run_case(CASES / f"mid_{p}.nml", 12)
    if ok:
        ok = finite(data)
        gok, _ = compare_golden_cells(data, GOLDEN / f"mid_{p}.csv", f"mid_{p} cells")
        sok = compare_summary(data, GOLDEN / f"mid_{p}_summary.csv", 1e-9, f"mid_{p} summary (err/tol)")
        ok = ok and gok and sok
    record(f"p_mid_pass[{p}]", ok, err.strip())


def test_base(p):
    runs = [("case", CASES / f"base_{p}.nml")]
    if p == "centered2_euler":
        runs += [("no-arg", None), ("pulse.nml", PULSE / "pulse.nml")]
    contents = []
    ok_all = True
    for label, case in runs:
        tmp = tempfile.mkdtemp(prefix="pulse_")
        code, _, err = run([] if case is None else [case], tmp)
        name = re.search(r"output_path\s*=\s*'([^']*)'", case.read_text()).group(1) if case else "OUTPUT.nc"
        path = Path(tmp) / name
        ok = code == 0 and err == "" and path.exists()
        if ok:
            data = load(path)
            ok = (data["h"].shape[0] == 600 and finite(data)
                  and np.array_equal(data["time"], np.arange(1, 601) * 1200.0)
                  and compare_summary(data, GOLDEN / f"base_{p}_summary.csv", 1e-8,
                                      f"base_{p} summary (err/tol)"))
            contents.append(path.read_bytes())
        ok_all = ok_all and ok
        if not ok:
            record(f"p_base_pass[{p}/{label}]", False, err.strip())
    if len(contents) > 1:
        same = all(c == contents[0] for c in contents)
        ok_all = ok_all and same
    record(f"p_base_pass[{p}]" + (" (3 runs identical)" if len(runs) == 3 else ""), ok_all)


def test_netcdf_format():
    ok, _, err, path = run_case(CASES / "tiny_centered2_euler.nml", 2)
    problems = []
    if not ok:
        record("p_netcdf_format_pass", False, err.strip())
        return
    expect_vars = {
        "x": (("x",), "m", "x coordinate"),
        "y": (("y",), "m", "y coordinate"),
        "time": (("time",), "s", "time since start"),
        "h": (("time", "y", "x"), "m", "surface displacement"),
        "u": (("time", "y", "x"), "m s-1", "eastward velocity"),
        "v": (("time", "y", "x"), "m s-1", "northward velocity"),
        "s": (("time", "y", "x"), "s-1", "relative vorticity"),
    }
    with netCDF4.Dataset(path) as d:
        if d.data_model != "NETCDF3_CLASSIC":
            problems.append(f"data_model {d.data_model}")
        if list(d.dimensions) != ["time", "y", "x"]:
            problems.append(f"dims {list(d.dimensions)}")
        if not d.dimensions["time"].isunlimited():
            problems.append("time not unlimited")
        if set(d.variables) != set(expect_vars):
            problems.append(f"variables {list(d.variables)}")
        for name, (dims, units, ln) in expect_vars.items():
            var = d.variables.get(name)
            if var is None:
                continue
            if var.dimensions != dims or var.dtype != np.float64:
                problems.append(f"{name} dims/type")
            if set(var.ncattrs()) != {"units", "long_name"} or var.units != units or var.long_name != ln:
                problems.append(f"{name} attrs")
        if not np.array_equal(d["x"][:], [0, 100000, 200000, 300000]):
            problems.append("x values")
        if not np.array_equal(d["y"][:], [0, 150000, 300000]):
            problems.append("y values")
        text = {"title": "pulse", "problem_id": "pulse", "problem_version": "0.3.0",
                "profile_id": "centered2_euler", "profile_version": "0.2.0",
                "rhs_id": "primitive_rhs", "rhs_version": "0.2.0",
                "boundary_id": "periodic", "boundary_version": "0.2.0",
                "space_id": "centered2", "space_version": "0.2.0",
                "time_id": "euler", "time_version": "0.2.0",
                "vorticity_id": "vorticity", "vorticity_version": "0.2.0"}
        ints = {"nx": 4, "ny": 3, "nsteps": 2}
        reals = {"dx": 100000.0, "dy": 150000.0, "dt": 1200.0, "depth_ref": 0.6, "gravity": 9.80665,
                 "nu": 20000.0, "f_cor": 7.29e-05, "x_c": 120000.0, "y_c": 100000.0,
                 "radius": 250000.0, "amplitude": 0.1}
        if set(d.ncattrs()) != set(text) | set(ints) | set(reals):
            problems.append(f"global attr set {sorted(set(d.ncattrs()) ^ (set(text) | set(ints) | set(reals)))}")
        for k, val in text.items():
            if not isinstance(d.getncattr(k), str) or d.getncattr(k) != val:
                problems.append(f"attr {k}")
        for k, val in ints.items():
            a = d.getncattr(k)
            if np.asarray(a).dtype != np.int32 or a != val:
                problems.append(f"attr {k}")
        for k, val in reals.items():
            a = d.getncattr(k)
            if np.asarray(a).dtype != np.float64 or a != val:
                problems.append(f"attr {k}")
    record("p_netcdf_format_pass", not problems, "; ".join(problems))


def version_ok(version, constraint):
    lo, hi = re.match(r">=(\S+) <(\S+)", constraint).groups()
    t = lambda s: tuple(int(x) for x in s.split("."))
    return t(lo) <= t(version) < t(hi)


def test_selection(p):
    ok, _, err, path = run_case(CASES / f"tiny_{p}.nml", 2)
    problems = []
    if ok:
        deps = yaml.safe_load((PROFILE_DIR / p / "deps.yaml").read_text())
        pdeps = yaml.safe_load((PULSE / "deps.yaml").read_text())
        role_attr = {"rhs": "rhs", "boundary": "boundary", "space": "space", "time": "time"}
        with netCDF4.Dataset(path) as d:
            if d.profile_id != p:
                problems.append("profile_id")
            pc = [x for x in pdeps["dependencies"]["profiles"] if x["profile_id"] == p][0]
            if not version_ok(d.profile_version, pc["version_constraint"]):
                problems.append("profile_version")
            for c in deps["dependencies"]["components"]:
                attr = role_attr[c["role"]]
                if d.getncattr(f"{attr}_id") != c["component_id"]:
                    problems.append(f"{attr}_id")
                if not version_ok(d.getncattr(f"{attr}_version"), c["version_constraint"]):
                    problems.append(f"{attr}_version")
            for c in pdeps["dependencies"]["components"]:
                if d.vorticity_id != c["component_id"] or not version_ok(d.vorticity_version, c["version_constraint"]):
                    problems.append("vorticity")
    record(f"p_selection_pass[{p}]", ok and not problems, (err.strip() + " " + "; ".join(problems)).strip())


def test_errors():
    cases = [
        ([CASES / "tiny_centered2_euler.nml", "extra"], "usage", "tiny_centered2_euler.nc"),
        ([CASES / "does_not_exist.nml"], "config_not_found", None),
    ]
    for name, code in [("read_error", "config_read_error"), ("unknown_profile", "unknown_profile"),
                       ("version_mismatch", "profile_version_mismatch")] + \
                      [(f"invalid_{v}", "invalid_parameter") for v in
                       ["nx", "ny", "dx", "dt", "nsteps", "depth", "gravity", "nu", "radius"]]:
        cases.append(([CASES / "errors" / f"{name}.nml"], code, f"{name}.nc"))
    for args, code, outname in cases:
        tmp = tempfile.mkdtemp(prefix="pulse_")
        rc, out, err = run(args, tmp)
        lines = err.splitlines()
        ok = (rc != 0 and len(lines) == 1 and lines[0].startswith(f"pulse: error: {code}: ")
              and not os.listdir(tmp) and out == "")
        label = Path(str(args[0])).stem + (" extra" if len(args) > 1 else "")
        record(f"p_errors_xfail[{label} -> {code}]", ok, err.strip())


def test_serial():
    p = subprocess.run(["ldd", str(EXE)], capture_output=True, text=True)
    bad = [l for l in p.stdout.splitlines() if re.search(r"mpi|gomp|omp\.so|iomp", l, re.I)]
    record("p_serial_pass", p.returncode == 0 and not bad, "; ".join(bad))


def main():
    if not EXE.exists():
        sys.exit("pulse executable not found; run `make all` first")
    print("== pulse")
    for p in IMPLEMENTED:
        test_rest(p)
    for p in IMPLEMENTED:
        test_tiny(p)
    for p in IMPLEMENTED:
        test_mid(p)
    for p in IMPLEMENTED:
        test_base(p)
    test_netcdf_format()
    for p in IMPLEMENTED:
        test_selection(p)
    test_errors()
    test_serial()

    print("  max deviation from golden:")
    for k, v in max_err.items():
        print(f"    {k:40s} {v:.3e}")
    nfail = sum(1 for _, ok, _ in results if not ok)
    print(f"  pulse: {len(results) - nfail} passed, {nfail} failed")
    sys.exit(1 if nfail else 0)


if __name__ == "__main__":
    main()

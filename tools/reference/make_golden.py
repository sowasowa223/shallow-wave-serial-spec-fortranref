"""Generate, or check, every expected value the specification quotes.

Usage (from the repository root):

    python3 -I tools/reference/make_golden.py --write   # regenerate
    python3 -I tools/reference/make_golden.py --check   # verify (CI)

Two kinds of output are produced:

* CSV files under ``spec/**/golden/``.
* Markdown blocks inside ``tests.md`` / ``tests.ja.md`` delimited by
  ``<!-- BEGIN GENERATED: <name> -->`` and ``<!-- END GENERATED: <name> -->``.

Source of the values: the ``pulse`` expected values (``golden/*.csv`` and the
``pulse_tiny_inline`` block) come from the Fortran reference
``tools/reference_fortran`` (the earlier in-house model adapted to the pulse
settings), which this script builds and runs; it needs gfortran,
and netcdf-fortran (``nf-config``). Every other
value comes from the Python reference ``swm_reference``.

``--write --force`` rewrites every file whose text differs, even within the
check tolerance (use it when the source of the values changes).

The case inputs below are the ones the ``tests.md`` files state in prose; a
change to either must be made to both.

``--check`` compares the text outside numbers exactly and each number with
``|new - old| <= CHECK_ATOL + CHECK_RTOL * |old|``: NumPy and libm builds round
differently in the last bits, and values that are zero in exact arithmetic
hold only rounding noise whose sign can change. ``--write`` rewrites only the
files that fail this comparison, so that regenerating in another environment
does not churn files whose values did not change.
"""

from __future__ import annotations

import argparse
import io
import pathlib
import os
import re
import subprocess
import sys
import tempfile

import numpy as np

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import swm_reference as ref  # noqa: E402

ROOT = pathlib.Path(__file__).resolve().parents[2]
SPEC = ROOT / "spec"
COMP = SPEC / "component/dynamics/shallow_water"
PULSE = SPEC / "problem/shallow_water/pulse"
FORTRAN_DIR = ROOT / "tools/reference_fortran"
FORTRAN_PROFILE = "centered2_euler"  # the only profile of pulse §4


CHECK_RTOL = 1e-9
CHECK_ATOL = 1e-20
NUMBER_RE = re.compile(r"[-+]?(?:\d+\.\d*|\.\d+|\d+)(?:[eE][-+]?\d+)?")


def same_values(old: str | None, new: str) -> bool:
    """True when old and new differ only in numbers, each within tolerance."""
    if old is None:
        return False
    if old == new:
        return True
    if NUMBER_RE.split(old) != NUMBER_RE.split(new):
        return False
    a, b = NUMBER_RE.findall(old), NUMBER_RE.findall(new)
    if len(a) != len(b):
        return False
    for x, y in zip(a, b):
        r, q = float(x), float(y)
        if not abs(q - r) <= CHECK_ATOL + CHECK_RTOL * abs(r):
            return False
    return True


def fmt(x: float) -> str:
    """Shortest repr that round-trips a double."""
    x = float(x)
    if x == 0.0:
        return "0"
    return repr(x)


def grid(nx, ny, fn):
    return np.array([[fn(i, j) for j in range(1, ny + 1)] for i in range(1, nx + 1)], dtype=float)


def md_array(name: str, a: np.ndarray) -> str:
    """Markdown table: rows j = ny..1 (north at top), columns i = 1..nx."""
    nx, ny = a.shape
    head = f"| {name} | " + " | ".join(f"i={i}" for i in range(1, nx + 1)) + " |"
    sep = "|---" * (nx + 1) + "|"
    rows = [
        f"| j={j} | " + " | ".join(fmt(a[i - 1, j - 1]) for i in range(1, nx + 1)) + " |"
        for j in range(ny, 0, -1)
    ]
    return "\n".join([head, sep, *rows])


def md_vector(name: str, a) -> str:
    return f"`{name}` = [" + ", ".join(str(int(x)) for x in a) + "]"


# ----------------------------------------------------------- component cases

NX, NY, DX, DY = 4, 3, 2.0, 4.0
NB43 = ref.periodic_neighbors(NX, NY)


def q_mixed():
    return grid(NX, NY, lambda i, j: i * i + 10.0 * j * j + i * j)


def u_mixed():
    return grid(NX, NY, lambda i, j: (i - 2.5) * (1.0 + 0.1 * j))


def v_mixed():
    return grid(NX, NY, lambda i, j: (j - 2.0) * (1.0 + 0.2 * i))


def blocks() -> dict[str, str]:
    b: dict[str, str] = {}

    # periodic
    ie, iw, jn, js = ref.periodic_neighbors(5, 3)
    b["periodic_basic"] = "\n".join(
        ["- " + md_vector(n, a) for n, a in zip(("ie", "iw", "jn", "js"), (ie, iw, jn, js))]
    )
    ie, iw, jn, js = ref.periodic_neighbors(3, 3)
    b["periodic_min"] = "\n".join(
        ["- " + md_vector(n, a) for n, a in zip(("ie", "iw", "jn", "js"), (ie, iw, jn, js))]
    )

    # advection components
    q, u, v = q_mixed(), u_mixed(), v_mixed()
    b["adv_inputs"] = "\n\n".join([md_array("q", q), md_array("u", u), md_array("v", v)])
    for sid, fn in ref.SPACE.items():
        b[f"{sid}_mixed"] = md_array("a", fn(DX, DY, u, v, q, NB43))
        b[f"{sid}_reversed"] = md_array("a", fn(DX, DY, -u, -v, q, NB43))

    # primitive_rhs
    h = grid(NX, NY, lambda i, j: 0.1 * i * i + 0.05 * j * j * j)
    uu = grid(NX, NY, lambda i, j: 0.2 * i - 0.3 * j * j)
    vv = grid(NX, NY, lambda i, j: 0.15 * i * j - 0.1 * i * i)
    ah = grid(NX, NY, lambda i, j: 0.01 * i)
    au = grid(NX, NY, lambda i, j: -0.02 * j)
    av = grid(NX, NY, lambda i, j: 0.03 + 0.0 * i)
    rh, ru, rv = ref.primitive_rhs(DX, DY, 0.5, 10.0, 0.25, 0.1, h, uu, vv, ah, au, av, NB43)
    b["rhs_inputs"] = "\n\n".join(
        [md_array(n, a) for n, a in zip(("h", "u", "v", "ah", "au", "av"), (h, uu, vv, ah, au, av))]
    )
    b["rhs_general"] = "\n\n".join(
        [md_array(n, a) for n, a in zip(("rh", "ru", "rv"), (rh, ru, rv))]
    )

    rh, ru, rv = ref.primitive_rhs(DX, DY, 0.5, 10.0, -0.25, 0.0, h, uu, vv, ah, au, av, NB43)
    b["rhs_edge"] = "\n\n".join(
        [md_array(n, a) for n, a in zip(("rh", "ru", "rv"), (rh, ru, rv))]
    )

    # vorticity
    us = grid(NX, NY, lambda i, j: 0.5 * j * j + 0.1 * i)
    vs = grid(NX, NY, lambda i, j: 0.25 * i * i * i - 0.2 * j)
    b["vort_inputs"] = "\n\n".join([md_array("u", us), md_array("v", vs)])
    b["vort_shear"] = md_array("s", ref.vorticity(DX, DY, us, vs, NB43))

    # time components
    th = grid(3, 2, lambda i, j: 0.01 * i - 0.02 * j)
    tu = grid(3, 2, lambda i, j: 0.1 * j + 0.0 * i)
    tv = grid(3, 2, lambda i, j: -0.05 * i * j)
    trh = grid(3, 2, lambda i, j: 1.0e-6 * i * j)
    tru = grid(3, 2, lambda i, j: -2.0e-6 * i + 0.0 * j)
    trv = grid(3, 2, lambda i, j: 3.0e-6 * j + 0.0 * i)
    names = ("h", "u", "v", "rh", "ru", "rv")
    b["time_inputs"] = "\n\n".join(md_array(n, a) for n, a in zip(names, (th, tu, tv, trh, tru, trv)))
    new = [ref.euler_advance(1200.0, q, r) for q, r in zip((th, tu, tv), (trh, tru, trv))]
    b["euler_general"] = "\n\n".join(md_array(n, a) for n, a in zip(("h_new", "u_new", "v_new"), new))

    # pulse tiny golden, inline for the baseline profile
    _, _, t, o, h0 = run_fortran(nml_values(FORTRAN_PROFILE, "tiny"), initial=True)
    parts = []
    parts.append("Initial state (t = 0, not written):\n\n" + md_array("h", h0))
    for n in range(2):
        for k in "huvs":
            parts.append(f"Record {n + 1} (time = {fmt(t[n])} s):\n\n" + md_array(k, o[k][n]))
    b["pulse_tiny_inline"] = "\n\n".join(parts)
    return b


# ----------------------------------------------------------- pulse cases

TINY = dict(
    nx=4, ny=3, dx=1.0e5, dy=1.5e5, dt=1200.0, nsteps=2,
    x_c=1.2e5, y_c=1.0e5, radius=2.5e5, nu=2.0e4,
)
MID = dict(nx=24, ny=22, nsteps=12)
BASE_RECORDS = (1, 100, 200, 300, 400, 500, 600)
MID_FULL_RECORDS = (1, 6, 12)


def tiny_config(p):
    return ref.PulseConfig(profile_id=p, **TINY)


def csv_full(x, y, t, o, records) -> str:
    out = io.StringIO()
    out.write("record,time,i,j,x,y,h,u,v,s\n")
    for n in records:
        for j in range(len(y)):
            for i in range(len(x)):
                vals = [o[k][n - 1, i, j] for k in "huvs"]
                out.write(
                    f"{n},{fmt(t[n - 1])},{i + 1},{j + 1},{fmt(x[i])},{fmt(y[j])},"
                    + ",".join(fmt(vv) for vv in vals)
                    + "\n"
                )
    return out.getvalue()


def csv_summary(t, o, records) -> str:
    out = io.StringIO()
    out.write("record,time," + ",".join(f"maxabs_{k},rms_{k}" for k in "huvs") + "\n")
    for n in records:
        cols = []
        for k in "huvs":
            a = o[k][n - 1]
            cols += [fmt(np.max(np.abs(a))), fmt(np.sqrt(np.mean(a * a)))]
        out.write(f"{n},{fmt(t[n - 1])}," + ",".join(cols) + "\n")
    return out.getvalue()


NML_ORDER = (
    "profile_id", "profile_version", "nx", "ny", "dx", "dy", "dt", "nsteps",
    "depth_ref", "gravity", "nu", "f_cor", "x_c", "y_c", "radius", "amplitude", "output_path",
)


def nml(values: dict) -> str:
    lines = ["&pulse_config"]
    for k in NML_ORDER:
        if k in values:
            v = values[k]
            v = f"'{v}'" if isinstance(v, str) else (str(v) if isinstance(v, int) else repr(float(v)))
            lines.append(f"  {k} = {v}")
    lines.append("/")
    return "\n".join(lines) + "\n"


def nml_values(p: str, case: str) -> dict:
    base = {"profile_id": p, "profile_version": "0.2.0", "output_path": f"{case}_{p}.nc"}
    return base | {"tiny": TINY, "rest": TINY | {"amplitude": 0.0}, "mid": MID, "base": {}}[case]


_FORTRAN_EXE: pathlib.Path | None = None


def fortran_exe() -> pathlib.Path:
    """Build tools/reference_fortran once, in a temporary directory."""
    global _FORTRAN_EXE
    if _FORTRAN_EXE is None:
        build = pathlib.Path(tempfile.mkdtemp(prefix="reffortran_"))
        subprocess.run(["make", "-s", "-C", str(FORTRAN_DIR), f"BUILD={build}"], check=True,
                       stdout=subprocess.DEVNULL)
        _FORTRAN_EXE = build / "wave.exe"
    return _FORTRAN_EXE


def run_fortran(values: dict, initial: bool = False):
    """Run the Fortran reference on a namelist; arrays are returned with the
    layout of swm_reference.run_pulse: o[k] has shape (nsteps, nx, ny)."""
    wd = pathlib.Path(tempfile.mkdtemp(prefix="reffortran_run_"))
    (wd / "case.nml").write_text(nml(values))
    env = dict(os.environ, PULSE_REF_DUMP=str(wd))
    subprocess.run([str(fortran_exe()), "case.nml"], cwd=wd, env=env, check=True,
                   stdout=subprocess.DEVNULL)
    d = ref.PulseConfig(**{k: v for k, v in values.items() if k in ref.PulseConfig.__dataclass_fields__})
    nx, ny, nt = d.nx, d.ny, d.nsteps
    raw = np.fromfile(wd / "fields.bin", dtype="=f8").reshape(4, nt, ny, nx)  # C order of Fortran (nx,ny,nt)
    o = {k: np.transpose(raw[n], (0, 2, 1)) for n, k in enumerate("huvs")}
    x = np.arange(nx, dtype=float) * d.dx  # the coordinates the reference writes, (i-1) dx
    y = np.arange(ny, dtype=float) * d.dy
    t = d.dt * np.arange(1, nt + 1, dtype=float)
    if not initial:
        return x, y, t, o
    h0 = np.fromfile(wd / "initial.bin", dtype="=f8").reshape(ny, nx).T
    return x, y, t, o, h0


def run_case(p: str, case: str):
    assert p == FORTRAN_PROFILE
    return run_fortran(nml_values(p, case))


def golden_files() -> dict[pathlib.Path, str]:
    files: dict[pathlib.Path, str] = {}
    g = PULSE / "golden"
    c = PULSE / "cases"
    d = ref.PulseConfig()
    files[PULSE / "pulse.nml"] = nml(
        {k: getattr(d, k) for k in NML_ORDER if hasattr(d, k)}
        | {"profile_version": "0.2.0", "output_path": "OUTPUT.nc"}
    )
    for p in ref.PROFILES:
        base = {"profile_id": p, "profile_version": "0.2.0"}
        files[c / f"tiny_{p}.nml"] = nml(base | TINY | {"output_path": f"tiny_{p}.nc"})
        files[c / f"rest_{p}.nml"] = nml(base | TINY | {"amplitude": 0.0, "output_path": f"rest_{p}.nc"})
        files[c / f"mid_{p}.nml"] = nml(base | MID | {"output_path": f"mid_{p}.nc"})
        files[c / f"base_{p}.nml"] = nml(base | {"output_path": f"base_{p}.nc"})
        x, y, t, o = run_case(p, "tiny")
        files[g / f"tiny_{p}.csv"] = csv_full(x, y, t, o, (1, 2))
        x, y, t, o = run_case(p, "mid")
        files[g / f"mid_{p}.csv"] = csv_full(x, y, t, o, MID_FULL_RECORDS)
        files[g / f"mid_{p}_summary.csv"] = csv_summary(t, o, range(1, 13))
        x, y, t, o = run_case(p, "base")
        files[g / f"base_{p}_summary.csv"] = csv_summary(t, o, BASE_RECORDS)
    return files


# ----------------------------------------------------------- driver

BLOCK_RE = re.compile(
    r"(<!-- BEGIN GENERATED: (?P<name>[\w]+) -->\n)(?P<body>.*?)(<!-- END GENERATED: (?P=name) -->)",
    re.S,
)


def render_md(text: str, b: dict[str, str]) -> str:
    def sub(m):
        name = m.group("name")
        if name not in b:
            raise KeyError(f"unknown generated block {name}")
        return m.group(1) + "\n" + b[name] + "\n\n" + m.group(4)

    return BLOCK_RE.sub(sub, text)


def main() -> int:
    ap = argparse.ArgumentParser()
    g = ap.add_mutually_exclusive_group(required=True)
    g.add_argument("--write", action="store_true")
    g.add_argument("--check", action="store_true")
    ap.add_argument("--force", action="store_true", help="with --write: rewrite any file whose text differs")
    args = ap.parse_args()

    b = blocks()
    targets: dict[pathlib.Path, str] = dict(golden_files())
    for md in sorted(SPEC.rglob("tests*.md")):
        text = md.read_text()
        targets[md] = render_md(text, b)

    bad = []
    for path, content in targets.items():
        old = path.read_text() if path.exists() else None
        if not same_values(old, content) or (args.force and old != content):
            if args.write:
                path.parent.mkdir(parents=True, exist_ok=True)
                path.write_text(content)
                print(f"wrote {path.relative_to(ROOT)}")
            else:
                bad.append(path)
    for path in bad:
        print(f"OUT OF DATE: {path.relative_to(ROOT)}", file=sys.stderr)
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())

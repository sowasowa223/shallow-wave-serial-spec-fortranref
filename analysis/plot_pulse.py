"""Run the pulse baseline and a comparison run, then draw h maps,
a Hovmöller diagram and time series.

Usage (from the repository root, after `make all`):

    python3 analysis/plot_pulse.py

Runs (outputs under analysis/runs/, ignored by git as *.nc):
  * baseline        spec/problem/shallow_water/pulse/pulse.nml (centered2_euler, f_cor = 7.29e-5)
  * f_cor = 0       the baseline with only f_cor set to 0 (not part of the spec)

Figures are written to analysis/figures/. Needs numpy, matplotlib, netCDF4.
"""

import pathlib
import subprocess

import matplotlib
import netCDF4 as nc
import numpy as np

matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
from matplotlib.colors import LinearSegmentedColormap  # noqa: E402

ROOT = pathlib.Path(__file__).resolve().parents[1]
EXE = ROOT / "pulse"
PULSE = ROOT / "spec/problem/shallow_water/pulse"
RUNS = ROOT / "analysis/runs"
FIGS = ROOT / "analysis/figures"


def run(name: str, nml_text: str) -> pathlib.Path:
    """Run ./pulse on nml_text in RUNS/name and return the output file."""
    d = RUNS / name
    d.mkdir(parents=True, exist_ok=True)
    for old in d.glob("*.nc"):
        old.unlink()
    (d / "config.nml").write_text(nml_text)
    subprocess.run([str(EXE), "config.nml"], cwd=d, check=True)
    (out,) = list(d.glob("*.nc"))
    return out


base_nml = (PULSE / "pulse.nml").read_text()
assert "f_cor = 7.29e-05" in base_nml
runs = [
    ("baseline  centered2_euler, f_cor = 7.29e-5", run("baseline", base_nml), "#257de0"),
    ("f_cor = 0 (comparison)", run("f_cor0", base_nml.replace("f_cor = 7.29e-05", "f_cor = 0.0")), "#f47230"),
]

FIGS.mkdir(parents=True, exist_ok=True)
div = LinearSegmentedColormap.from_list("div", ["#0f4a96", "#6aabf1", "#efefef", "#f08a8a", "#a8282a"])
TXT, SUB, GRID = "#191919", "#666666", "#e6e6e6"
plt.rcParams.update({"font.size": 10, "axes.edgecolor": SUB, "axes.labelcolor": TXT,
                     "xtick.color": SUB, "ytick.color": SUB, "axes.titlecolor": TXT})
D = [(n, nc.Dataset(p), c) for n, p, c in runs]
d0 = D[0][1]
x = d0["x"][:] / 1e3
y = d0["y"][:] / 1e3
t = d0["time"][:] / 86400
H = float(getattr(d0, "depth_ref", 0.6))
g = float(getattr(d0, "gravity", 9.80665))
V = 0.1

# 1. h maps at four records
recs = [1, 100, 300, 600]
fig, ax = plt.subplots(2, 4, figsize=(15, 7.6), constrained_layout=True)
for r, (name, d, _) in enumerate(D):
    for c, n in enumerate(recs):
        a = ax[r, c]
        h = d["h"][n - 1]
        im = a.pcolormesh(x, y, h, cmap=div, vmin=-V, vmax=V, shading="nearest")
        a.contour(x, y, h, levels=[-0.02, 0.02], colors=[SUB], linewidths=0.6)
        a.set_aspect("equal")
        a.set_title(f"record {n}  (t = {t[n - 1]:.2f} day)", fontsize=10)
        if c == 0:
            a.set_ylabel(f"{name}\n\ny [km]")
        if r == 1:
            a.set_xlabel("x [km]")
fig.colorbar(im, ax=ax, shrink=0.8, label="h  surface height anomaly [m]  (contours ±0.02 m)")
fig.suptitle("pulse: h at records 1/100/300/600", fontsize=12)
fig.savefig(FIGS / "pulse_h_maps.png", dpi=130)

# 2. Hovmöller diagram along y = y_c
j = int(np.argmin(np.abs(y - 2000)))
c0 = np.sqrt(g * H) * 86400 / 1e3  # km/day
fig, ax = plt.subplots(1, 2, figsize=(12, 5.5), constrained_layout=True, sharey=True)
for a, (name, d, _) in zip(ax, D):
    im = a.pcolormesh(x, t, d["h"][:, j, :], cmap=div, vmin=-V, vmax=V, shading="nearest")
    a.set_title(name)
    a.set_xlabel(f"x [km]  (along y = {y[j]:.0f} km)")
    for s in (1, -1):
        a.plot(2000 + s * (400 + c0 * t), t, ls="--", lw=1, color=SUB)
    a.set_xlim(x[0] - 50, x[-1] + 50)
ax[0].set_ylabel("time [day]")
ax[1].text(x[-1] - 30, t[-1] * 0.97, f"c = √(gH) = {np.sqrt(g * H):.1f} m/s",
           ha="right", va="top", color=SUB, fontsize=9)
fig.colorbar(im, ax=ax, shrink=0.85, label="h [m]")
fig.suptitle("Hovmöller diagram of h (dashed: front of a free gravity wave without rotation)", fontsize=12)
fig.savefig(FIGS / "pulse_hovmoller.png", dpi=130)

# 3. time series: two measures, two panels
fig, ax = plt.subplots(1, 2, figsize=(12, 4.2), constrained_layout=True)
for name, d, col in D:
    h, u, v = d["h"][:], d["u"][:], d["v"][:]
    n = len(d["time"])
    ax[0].plot(t[:n], np.abs(h).reshape(n, -1).max(1), color=col, lw=2, label=name)
    ax[1].plot(t[:n], np.sqrt(u * u + v * v).reshape(n, -1).max(1), color=col, lw=2, label=name)
ax[0].set_title("max |h| [m]")
ax[1].set_title("max speed √(u²+v²) [m/s]")
for a in ax:
    a.set_xlabel("time [day]")
    a.grid(color=GRID, lw=0.8)
    a.spines[["top", "right"]].set_visible(False)
ax[0].legend(frameon=False)
fig.savefig(FIGS / "pulse_timeseries.png", dpi=130)
print(f"wrote {FIGS.relative_to(ROOT)}/pulse_h_maps.png, pulse_hovmoller.png, pulse_timeseries.png")

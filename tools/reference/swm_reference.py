"""Independent reference implementation of the shallow-wave specification.

This module transcribes the formulas of the Controlled Specs under ``spec/``
in Python/NumPy. It exists to generate the expected values that the
``tests.md`` files and the ``golden/`` data of the ``pulse`` problem quote,
and to let a reviewer check those values. It shares no code with any
implementation under ``src/``.

Index convention: arrays have shape ``(nx, ny)`` and Python index
``[i-1, j-1]`` holds the cell ``(i, j)`` of the specification, whose
coordinates are ``x = (i-1) dx`` and ``y = (j-1) dy``.
"""

from __future__ import annotations

import math
from dataclasses import dataclass, field

import numpy as np

# ---------------------------------------------------------------- periodic


def periodic_neighbors(nx: int, ny: int):
    """periodic__neighbors: 1-based neighbor index tables."""
    if nx < 3 or ny < 3:
        return None
    i = np.arange(1, nx + 1)
    j = np.arange(1, ny + 1)
    ie = np.mod(i, nx) + 1
    iw = np.mod(i + nx - 2, nx) + 1
    jn = np.mod(j, ny) + 1
    js = np.mod(j + ny - 2, ny) + 1
    return ie, iw, jn, js


def _east(q, nb):
    return q[nb[0] - 1, :]


def _west(q, nb):
    return q[nb[1] - 1, :]


def _north(q, nb):
    return q[:, nb[2] - 1]


def _south(q, nb):
    return q[:, nb[3] - 1]


def dx_c(q, dx, nb):
    return (_east(q, nb) - _west(q, nb)) / (2.0 * dx)


def dy_c(q, dy, nb):
    return (_north(q, nb) - _south(q, nb)) / (2.0 * dy)


def lap(q, dx, dy, nb):
    return (_east(q, nb) - 2.0 * q + _west(q, nb)) / (dx * dx) + (
        _north(q, nb) - 2.0 * q + _south(q, nb)
    ) / (dy * dy)


# ---------------------------------------------------------------- space


def centered2_advect(dx, dy, u, v, q, nb):
    return -(u * dx_c(q, dx, nb)) - (v * dy_c(q, dy, nb))


SPACE = {"centered2": centered2_advect}

# ---------------------------------------------------------------- rhs


def primitive_rhs(dx, dy, H, g, f, nu, h, u, v, ah, au, av, nb):
    rh = ah - H * (dx_c(u, dx, nb) + dy_c(v, dy, nb)) + nu * lap(h, dx, dy, nb)
    ru = au - g * dx_c(h, dx, nb) + f * v + nu * lap(u, dx, dy, nb)
    rv = av - g * dy_c(h, dy, nb) - f * u + nu * lap(v, dx, dy, nb)
    return rh, ru, rv


# ---------------------------------------------------------------- time


def euler_advance(dt, q, r):
    return q + dt * r


# ---------------------------------------------------------------- diag


def vorticity(dx, dy, u, v, nb):
    return dx_c(v, dx, nb) - dy_c(u, dy, nb)


# ---------------------------------------------------------------- problem

PROFILES = {
    "centered2_euler": ("centered2", "euler"),
}


@dataclass
class PulseConfig:
    profile_id: str = "centered2_euler"
    nx: int = 42
    ny: int = 42
    dx: float = 100000.0
    dy: float = 100000.0
    dt: float = 1200.0
    nsteps: int = 600
    depth_ref: float = 0.6
    gravity: float = 9.80665
    nu: float = 0.0002
    f_cor: float = 7.29e-5
    x_c: float = 2000000.0
    y_c: float = 2000000.0
    radius: float = 400000.0
    amplitude: float = 0.1
    mutations: set = field(default_factory=set)


def bump(z, zc, radius):
    r = np.abs(z - zc) / radius
    return np.where(r < 1.0, np.cos(r) ** 2, 0.0)


def initial_state(c: PulseConfig):
    x = np.arange(c.nx, dtype=float) * c.dx
    y = np.arange(c.ny, dtype=float) * c.dy
    bx = bump(x, c.x_c, c.radius)
    by = bump(y, c.y_c, c.radius)
    h = c.amplitude * (bx[:, None] * by[None, :])
    u = np.zeros((c.nx, c.ny))
    v = np.zeros((c.nx, c.ny))
    return x, y, h, u, v


def run_pulse(c: PulseConfig):
    """Return x, y, times, and arrays h,u,v,s of shape (nsteps, nx, ny)."""
    space_id, time_id = PROFILES[c.profile_id]
    adv = SPACE[space_id]
    nb = periodic_neighbors(c.nx, c.ny)
    m = c.mutations
    f = 0.0 if "drop_coriolis" in m else c.f_cor
    nu = 0.0 if "drop_diffusion" in m else c.nu

    def rhs(h, u, v):
        if "drop_advection" in m:
            ah = au = av = np.zeros_like(h)
        else:
            ah, au, av = adv(c.dx, c.dy, u, v, h, nb), adv(c.dx, c.dy, u, v, u, nb), adv(
                c.dx, c.dy, u, v, v, nb
            )
        return primitive_rhs(c.dx, c.dy, c.depth_ref, c.gravity, f, nu, h, u, v, ah, au, av, nb)

    x, y, h, u, v = initial_state(c)
    out = {k: np.empty((c.nsteps, c.nx, c.ny)) for k in "huvs"}
    for n in range(c.nsteps):
        r0 = rhs(h, u, v)
        assert time_id == "euler"
        h, u, v = (euler_advance(c.dt, q, r) for q, r in zip((h, u, v), r0))
        s = vorticity(c.dx, c.dy, u, v, nb)
        for k, a in zip("huvs", (h, u, v, s)):
            out[k][n] = a
    times = c.dt * np.arange(1, c.nsteps + 1, dtype=float)
    return x, y, times, out


if __name__ == "__main__":  # pragma: no cover - quick smoke run
    x, y, t, o = run_pulse(PulseConfig(nx=24, ny=22, nsteps=12))
    for k in "huvs":
        print(k, float(np.max(np.abs(o[k][-1]))))
    print("f check", 2 * 7.29e-5 * math.sin(math.pi / 6))

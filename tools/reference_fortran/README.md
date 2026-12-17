# Fortran reference (pulse, profile `centered2_euler`)

The earlier in-house 2D shallow-wave model (`2d_shallow_wave`, Sowa Shiohama, 12/11/2024),
adapted to the settings of the `pulse` problem spec. It is the reference for the `pulse`
expected values of the profile `centered2_euler` only (`golden/*_centered2_euler*` and the
`pulse_tiny_inline` block of `tests.md`). `tools/reference/make_golden.py` builds it with
`make BUILD=<tmpdir>` and runs it; nothing else uses it. Implementations under `src/` must not
consult it (pulse §1).

Changes from the original model, each to match the spec:

| # | original | here | spec |
|---|---|---|---|
| 1 | parameters fixed at compile time | read from `&pulse_config` (same defaults as §5) | §5 |
| 2 | first physical cell at `x = dx` (halo at 0) | first physical cell at `x = 0` | §2 |
| 3 | halo of the initial state left at 0 | periodic boundary applied before the first step | §3 |
| 4 | `h = (A B(x)) (A B(y))` — peak `A²` | `h = A (B(x) B(y))` — peak `A` | §6 |
| 5 | y advection divided by `2 dx` | divided by `2 dy` | `centered2` |
| 6 | Coriolis `2 Ω sin(π/6)` with a 10-digit π | `f_cor` from the namelist (`7.29e-5`) | §5 |
| 7 | whole array with halo, x and y dimension names swapped | physical cells only, layout of §8 | §8 |

Only `centered2_euler` is computed; any other `profile_id` stops with an error.

`PULSE_REF_DUMP=<dir>` makes it also write the exact values as raw float64 for
`make_golden.py`: `initial.bin` (`h` at t = 0, shape `(nx, ny)`) and `fields.bin`
(`h, u, v, s`, each `(nx, ny, nsteps)`), Fortran order.

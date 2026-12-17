# Controlled Spec: periodic surface pulse (problem spec)

[日本語](controlled_spec.ja.md) · English

## 0. Meta information
- `spec_id`: `pulse`
- `spec_version`: `0.4.0`
- `status`: `controlled_draft`
- `spec_kind`: `problem`
- `domain`: `dynamics`
- `family`: `shallow_water`

## 1. Problem definition
A single-process, single-thread model evolves a surface displacement `h` and horizontal velocities `u`, `v` on a flat, doubly periodic plane from a localized initial bump at rest, and writes every step to a NetCDF file. The continuous equations are
$$
\partial_t h = -u\,\partial_x h - v\,\partial_y h - H(\partial_x u + \partial_y v) + \nu\nabla^2 h
$$
$$
\partial_t u = -u\,\partial_x u - v\,\partial_y u - g\,\partial_x h + f v + \nu\nabla^2 u
$$
$$
\partial_t v = -u\,\partial_x v - v\,\partial_y v - g\,\partial_y h - f u + \nu\nabla^2 v
$$
with constant reference depth `H`, gravity `g`, Coriolis parameter `f` and diffusivity `ν`. The continuity equation is linearized (divergence coefficient `H`) while advection is kept; this is the intended model. Their discrete form is defined by the components the profile selects (§4); this spec does not restate it.

Origin: the numerical choices of the baseline (centered differences, forward Euler, the initial bump of §6) follow an earlier in-house shallow-wave model. This specification is self-contained: that model's code is not needed and must not be consulted to resolve a question this spec leaves open; such a question is a defect of this spec.

## 2. Variables, coordinates and units
| name | meaning | unit |
|---|---|---|
| `h` | surface displacement from rest | m |
| `u`, `v` | eastward, northward velocity | m/s |
| `s` | relative vorticity `∂v/∂x - ∂u/∂y` (diagnostic) | 1/s |
| `x`, `y` | cell coordinates, `x = (i-1) dx`, `y = (j-1) dy` | m |
| `time` | time at the end of step `n`, `n dt` | s |

All fields are `float64` arrays `(nx, ny)` with 1-based indices (`spec/CONVENTIONS.md` §3).

## 3. Domain and boundary
The domain is `[0, nx dx) × [0, ny dy)`, periodic in both directions, with no duplicated endpoint. The boundary is applied only through the neighbor tables of `periodic__neighbors`, computed once at initialization.

## 4. Adopted profile and components
- The profile is selected at run time by `profile_id` and `profile_version` (§5). The only selectable profile is `centered2_euler`, at version `0.2.0`; it is the default, recorded in [deps.yaml](deps.yaml), and every implementation implements it.
- The selected profile supplies `primitive_rhs`, `periodic`, a space component and a time component (each profile's `deps.yaml`). This problem additionally uses `vorticity` directly, the same for every profile ([deps.yaml](deps.yaml)).

## 5. Run-time configuration
The executable is invoked as `pulse [config_path]`.
- With no argument it reads no file and runs the baseline: every variable takes its default below.
- With one argument it reads the Fortran namelist group `&pulse_config` from that file. A variable absent from the group keeps its default.
- More than one argument is the error `usage`.
- The file must contain the group `&pulse_config`. A file without it (for example an empty file, or one holding only another group) is the error `config_read_error`, as is a file that exists but cannot be opened for reading.

| variable | type | default | constraint |
|---|---|---|---|
| `profile_id` | character(len=64) | `'centered2_euler'` | one of §4 |
| `profile_version` | character(len=16) | `'0.2.0'` | equals the version of `profile_id` in §4 |
| `nx`, `ny` | integer | `42`, `42` | `>= 3` |
| `dx`, `dy` | real(dp) [m] | `100000.0`, `100000.0` | `> 0` |
| `dt` | real(dp) [s] | `1200.0` | `> 0` |
| `nsteps` | integer | `600` | `>= 1` |
| `depth_ref` (`H`) | real(dp) [m] | `0.6` | `> 0` |
| `gravity` (`g`) | real(dp) [m/s²] | `9.80665` | `> 0` |
| `nu` (`ν`) | real(dp) [m²/s] | `0.0002` | `>= 0` |
| `f_cor` (`f`) | real(dp) [1/s] | `7.29e-5` | finite |
| `x_c`, `y_c` | real(dp) [m] | `2000000.0`, `2000000.0` | finite |
| `radius` | real(dp) [m] | `400000.0` | `> 0` |
| `amplitude` | real(dp) [m] | `0.1` | finite |
| `output_path` | character(len=256) | `'OUTPUT.nc'` | — |

A constraint on a real variable holds only for a finite value that satisfies it: NaN and ±Infinity fail every constraint of this table (this matches `primitive_rhs` §4, which requires finite parameters). The constraints are checked in the order of the rows of this table, and the first variable that fails is the one reported by `invalid_parameter` (§9).

`f_cor = 7.29e-5` is the value `2 Ω sin(π/6)` with `Ω = 7.29e-5 s⁻¹`, written as the decimal literal so that every implementation uses the same double. [pulse.nml](pulse.nml) lists the defaults explicitly; running it is identical to running with no argument.

## 6. Initial state
At `t = 0`, `u = v = 0` and
$$
h(x, y) = A\,B(x; x_c)\,B(y; y_c),\qquad
B(z; z_c)=\begin{cases}\cos^2 r & r<1\\ 0 & r\ge 1\end{cases},\qquad r=\frac{|z-z_c|}{R}
$$
with `A = amplitude`, `R = radius`, and `cos` of an argument in radians. Two properties are intended and must be kept:
- **The bump is discontinuous at `r = 1`**: it falls from `cos²(1) ≈ 0.292` of the peak to `0`. This reproduces the original model; it is not `cos²(π r / 2)`.
- **The distance `|z - z_c|` is not periodic.** When the bump reaches the first or last cell of a direction (for example `|(nx-1) dx - x_c| < R`), it is cut by the domain edge and the field jumps across the periodic seam. This happens in the `mid` test case (`nx = 24`: the last column has `r = 0.75`, the first `r = 5`) and is intended. The initial state is not wrapped.

In double precision, in this order: `r = abs(z - z_c) / R`; `c = cos(r)`; `B = c * c` if `r < 1`, otherwise `B = 0`; then `h = A * (B(x; x_c) * B(y; y_c))`.

The initial state is not written to the output.

## 7. Integration algorithm and traceability
Initialization, in this order: parse the command line; read the configuration; resolve and check the profile; check the parameters of §5 (all errors of §9 are detected here, before the output file is created); compute the neighbor tables; set the initial state; create the output file (§8). `periodic__neighbors` accepts every grid that passes §5; should it nevertheless return `guard_pass` false, that is the error `component_guard_failed`, detected before the output file is created.

Right-hand side of a stage state `Q = (h, u, v)`: `ah = A(h)`, `au = A(u)`, `av = A(v)` with the selected space component, each called with the `u`, `v` of `Q`; then `primitive_rhs__evaluate(Q, ah, au, av)`.

Each step `n = 1..nsteps` runs the stage protocol of the selected time component (`euler` §3) with this right-hand side, then diagnoses `s = vorticity__diagnose(u, v)` from the new state, then writes record `n` with `time = n dt` (computed as `real(n) * dt`). A component that returns `guard_pass` false during the run is the error `component_guard_failed`.

The output carries, as global attributes, the problem, the selected profile and every component used, with their versions (§8).

## 8. Output file
`output_path` is created (replacing an existing file) in the NetCDF classic format (CDF-1, as `nf90_create(path, NF90_CLOBBER, ...)` creates it).

Dimensions, in this definition order: `time` (unlimited), `y` = `ny`, `x` = `nx`. The order in which variables and attributes are defined is not specified.

| variable | dimensions (CDL order) | type | `units` | `long_name` |
|---|---|---|---|---|
| `x` | `(x)` | double | `m` | `x coordinate` |
| `y` | `(y)` | double | `m` | `y coordinate` |
| `time` | `(time)` | double | `s` | `time since start` |
| `h` | `(time, y, x)` | double | `m` | `surface displacement` |
| `u` | `(time, y, x)` | double | `m s-1` | `eastward velocity` |
| `v` | `(time, y, x)` | double | `m s-1` | `northward velocity` |
| `s` | `(time, y, x)` | double | `s-1` | `relative vorticity` |

`x(i) = (i-1) dx`, `y(j) = (j-1) dy`. The element `h(n, j, i)` in CDL order is the value of cell `(i, j)` after step `n`; in Fortran with netcdf-fortran the array `h(1:nx, 1:ny)` is written with `start = [1, 1, n]`, `count = [nx, ny, 1]`.

Global attributes:
- text: `title = "pulse"`, `problem_id`, `problem_version`, `profile_id`, `profile_version`, `rhs_id`, `rhs_version`, `boundary_id`, `boundary_version`, `space_id`, `space_version`, `time_id`, `time_version`, `vorticity_id`, `vorticity_version` (IDs and versions of this spec, the selected profile and each component);
- integer: `nx`, `ny`, `nsteps`;
- double: `dx`, `dy`, `dt`, `depth_ref`, `gravity`, `nu`, `f_cor`, `x_c`, `y_c`, `radius`, `amplitude`.

Each record is written after its step completes and the file is synchronized (`nf90_sync`) after each record, so that a run that stops early leaves every completed record readable. The file is closed at the end of the run. Records hold exactly `nsteps` entries.

## 9. Errors and exit status
On an error the program writes one line `pulse: error: <code>: <detail>` to standard error and ends with a nonzero exit status. Every error except `component_guard_failed` and `output_error` is detected before the output file is created; in those cases `output_path` is neither created nor modified.

The line is the only output on standard error. Fortran `STOP` and `ERROR STOP` may write text of their own there (gfortran does), so an implementation may end the program by other means, for example by calling the C library function `exit` with a nonzero status through `ISO_C_BINDING` (`bind(C, name="exit")`), which is Fortran 2008 interoperability and allowed by the target.

Codes, checked in this order:

| code | condition |
|---|---|
| `usage` | more than one command-line argument |
| `config_not_found` | `config_path` does not exist |
| `config_read_error` | the file cannot be opened, or the namelist cannot be read (no `&pulse_config` group, syntax error, unknown variable, wrong type) |
| `unknown_profile` | `profile_id` is not one of §4 |
| `profile_version_mismatch` | `profile_version` is not the version of `profile_id` in §4 |
| `invalid_parameter` | a constraint of §5 fails (the detail names the first failing variable) |
| `component_guard_failed` | a component returned `guard_pass` false (at initialization or during the run, §7) |
| `output_error` | a NetCDF call failed |

On success the exit status is `0` and nothing is written to standard error.

## 10. Prohibitions
- Forbid automatic substitution of a profile or version, and forbid changing the selection anywhere but in the configuration of §5.
- Forbid restating a component formula here or in the main program; the step calls the published operations of §7.
- Forbid any damping, filtering or limiting not defined by a selected component, including to suppress the growth noted in the `centered2_euler` profile.
- Forbid MPI, OpenMP and any other parallel runtime: the executable runs as one process without a launcher.
- Forbid writing the initial state or any record other than those of §8.

## 11. Tests reference
`tests.md` in this directory, `test_profile_version` `0.4.0`; its cases are the namelist files under `cases/` and its expected values are under `golden/`.

# Specification conventions

[日本語](CONVENTIONS.ja.md) · English

`spec_version=0.2.1`

This document fixes the rules every `controlled_spec.md`, `tests.md` and `deps.yaml` of this repository follows. A spec that contradicts it is wrong; an implementer who finds a contradiction reports it instead of choosing.

## 1. Canonical language

The English documents (`*.md`) are canonical. The Japanese documents (`*.ja.md`) are translations that share every ID, formula, number and structured block. When the two disagree, the English text governs and the disagreement is a defect of the Japanese text.

## 2. Spec kinds and layout

| `spec_kind` | Directory | Files | Role |
|---|---|---|---|
| `component` | `spec/component/dynamics/shallow_water/<id>/` | `controlled_spec.md`, `tests.md`, `deps.yaml` | One reusable operation with a fixed published signature |
| `profile` | `spec/profile/dynamics/shallow_water/<id>/` | `controlled_spec.md`, `deps.yaml` | Selects components and constrains their versions; publishes no code and has no tests |
| `problem` | `spec/problem/shallow_water/<id>/` | `controlled_spec.md`, `tests.md`, `deps.yaml`, `golden/`, `<id>.nml` | The executable experiment: configuration, composition of components, output |
| target | `spec/targets/<id>.yaml` | — | The implementation environment (language, libraries, build); carries no physics |

`spec/registry/spec_catalog.yaml` lists every spec with its kind, version and paths.

Boundary rules (from spec2science):

- A `component` states no case settings (grid sizes, step counts, experiment parameters).
- A `profile` introduces no equation; it only selects components.
- A `problem` does not restate a component's formula; it references the component by ID.
- A `tests.md` does not define a discretization; it states inputs and judgments.

## 3. Arrays, indices and grid

- Every field is a double-precision (`float64`) array of shape `(nx, ny)` holding interior cells only. There are no halo or ghost cells.
- Indices are 1-based: cell `(i, j)` has `i = 1..nx`, `j = 1..ny`. Its coordinates are `x = (i-1) dx`, `y = (j-1) dy`. The periodic endpoint is not duplicated.
- `i` increases toward the east, `j` toward the north. "East neighbor" means index `ie(i)`, "west" `iw(i)`, "north" `jn(j)`, "south" `js(j)`, as published by the `periodic` component.
- In the Fortran binding, `(nx, ny)` is the declared shape `(1:nx, 1:ny)`. In NetCDF (C order) the same array appears as `(y, x)`.

## 4. Published interface blocks

Each component's §5.1 contains a YAML block in the language-neutral vocabulary of spec2science:

- `module_parameters`: named constants the signatures use (`dp: float64`).
- `procedures`: each with `kind` (`subroutine`), `name` and `args`.
- each argument: `name`, `rank` (0 for a scalar), `intent` (`in` / `out`), `spec.type` (`real` / `integer` / `logical`), `spec.kind` (`dp` for reals; integers and logicals take the default kind) and, for an array, `dims` (one extent expression per dimension).

The procedure name is `<spec_id>__<operation>`. The generated source must publish exactly these names, with exactly these argument names, order, types, ranks, shapes and intents, and must add no procedure prefix the block does not declare. The Fortran binding is: `integer, parameter :: dp = real64` from `iso_fortran_env`; `real(dp)` for `real`/`dp`; explicit-shape dummy arrays with the listed `dims`; default `integer` and `logical`; one module per component named `<spec_id>_mod`, which publishes exactly the procedures of its block and the constants of its `module_parameters` (such as `dp`), and no other name.

Every operation has a final `logical, intent(out) :: guard_pass`. It is `.true.` when the inputs satisfy the component's §4 and `.false.` otherwise. When it is `.false.`, the operation returns without stopping the program and the values of its other `intent(out)` arguments are unspecified. No operation prints, reads files, keeps state between calls, or modifies an `intent(in)` argument.

## 5. Versions and compatibility

- Versions are `MAJOR.MINOR.PATCH`. While `MAJOR` is `0`, a change of `MINOR` is breaking and a change of `PATCH` is not.
- A change to a formula, a signature, a guard, a test input or a judgment releases a new version of the spec it is in. A change to wording only releases a new `PATCH`.
- A version constraint is written `">=A <B"` and holds for version `V` when `A <= V < B`, comparing the three integers in order.
- `deps.yaml` of a profile constrains each component it selects. `deps.yaml` of a problem constrains the profile it adopts by default and each component it uses directly.
- The executable selects one profile by exact ID and exact version at run time (see the problem spec). It never substitutes another profile or version.

## 6. Tests

- A `tests.md` names its cases and states every input by a closed form or an explicit value. Nothing is left for the implementer to choose. A closed form is evaluated in double precision in the order written; where its values are also printed, the printed values are authoritative.
- Expected values printed in `tests.md` between `<!-- BEGIN GENERATED -->` markers and the files under `golden/` are produced by `tools/reference/make_golden.py` from the independent reference `tools/reference/swm_reference.py`, except those of the `pulse` problem, which it produces from the Fortran reference `tools/reference_fortran/` (see the `pulse` `tests.md` §2). They are part of the spec. Do not edit them by hand; CI regenerates and compares them.
- Unless a test says otherwise, a real value `q` matches its expected value `r` when `|q - r| <= atol + rtol |r|`, with `atol` and `rtol` stated by the test.
- `expected_outcome: pass` means `guard_pass` is true and every judgment holds. `expected_outcome: xfail` means the operation refuses the input: `guard_pass` is false.
- Arrays in markdown tables are printed with the northernmost row (`j = ny`) first and `i` increasing to the right.

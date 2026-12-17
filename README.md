# Serial 2D shallow-wave model specification

[日本語](README.ja.md) · English

Specification for a single-process, single-thread Fortran model that evolves a surface displacement and horizontal velocities on a flat, doubly periodic plane and writes every step to NetCDF. It follows the conventions of [spec2science](https://github.com/seiya/spec2science): every component publishes a fixed, language-neutral signature, every component and problem has a `tests.md` with concrete inputs and expected values, and nothing is left for the implementer (human or LLM) to choose.

Start with [spec/CONVENTIONS.md](spec/CONVENTIONS.md): array layout, interface blocks, version rules, test vocabulary. The English documents are canonical; the Japanese documents are translations.

| Reading order | What it defines |
|---|---|
| [pulse](spec/problem/shallow_water/pulse/controlled_spec.md) ([tests](spec/problem/shallow_water/pulse/tests.md)) | The executable: configuration (namelist), initial state, step composition, NetCDF output, errors |
| [centered2_euler](spec/profile/dynamics/shallow_water/centered2_euler/controlled_spec.md) | Profile: which components a run uses (the only one, and the default) |
| [primitive_rhs](spec/component/dynamics/shallow_water/primitive_rhs/controlled_spec.md) · [periodic](spec/component/dynamics/shallow_water/periodic/controlled_spec.md) · [centered2](spec/component/dynamics/shallow_water/centered2/controlled_spec.md) · [euler](spec/component/dynamics/shallow_water/euler/controlled_spec.md) · [vorticity](spec/component/dynamics/shallow_water/vorticity/controlled_spec.md) | Components: one operation each, with its signature (§5.1) and its `tests.md` |
| [fortran_cpu_serial](spec/targets/fortran_cpu_serial.yaml) | Implementation target: compiler, flags, libraries, layout |
| [spec_catalog.yaml](spec/registry/spec_catalog.yaml) | Every spec with its version and paths |

## Selecting a profile

The executable reads the namelist `&pulse_config` ([pulse.nml](spec/problem/shallow_water/pulse/pulse.nml) shows the baseline): `profile_id` and `profile_version` select the profile at run time, and an unknown ID, a wrong version or an unimplemented profile stops the run before any output is written.

## Extending

- **A new spatial operator**: add a component with the signature of `centered2__advect` under its own name, its `tests.md`, a profile that selects it, and the profile to `pulse` §4.
- **A new time scheme**: add a component and its stage protocol (as in `euler` §3); the stage protocol is listed in `pulse` §7, so the problem spec gains a new version.
- Any change to a formula, a signature or a test releases a new version (`spec/CONVENTIONS.md` §5).

## Expected values and CI

`tools/reference/swm_reference.py` is an independent Python/NumPy transcription of the specs. `tools/reference_fortran/` is the earlier in-house Fortran model adapted to the `pulse` settings; it is the reference for the `pulse` expected values, and the Python reference for the component tests. `tools/reference/make_golden.py` builds and runs both and produces every expected value in the `tests.md` files and under `pulse/golden/`; `tools/check_specs.py` checks the catalog, versions, dependencies, translations, links and that the expected values are up to date. Both run in CI.

```bash
pip install -r requirements.txt   # plus gfortran and netcdf-fortran (nf-config) for tools/reference_fortran
python3 -I tools/check_specs.py
```

## Origin

The baseline's numerical choices (centered differences, forward Euler, the `cos²` bump with its intentional cut at `r = 1`) follow an earlier in-house shallow-wave model. The specification is self-contained: that model's code is not needed.

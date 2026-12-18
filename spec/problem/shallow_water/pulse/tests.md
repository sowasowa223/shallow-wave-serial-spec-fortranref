# Tests: pulse (problem)

[日本語](tests.ja.md) · English

## 0. Meta information
- `test_profile_id`: `pulse_l1`
- `test_profile_version`: `0.4.1`
- `spec_ref`: `pulse` `0.4.1`

## 1. Purpose
Verify the assembled executable: rest state, step composition against values small enough to check by hand, a multi-step integration on a non-square grid compared with the independent reference, the 600-step baseline, the output file format, profile selection and every error of §9. The component tests (`spec/component/**/tests.md`) are run as well; this suite does not repeat them.

Profiles: each test marked *per profile* is run for every profile of pulse §4 (only `centered2_euler`).

## 2. Cases
Every case is a namelist file under [cases/](cases/). Below, `<cases>` stands for the absolute path of that directory: a run of the case `<file>` is `pulse <cases>/<file>`, started in an empty working directory, and `output_path`, which every case gives as a relative path, is resolved against that working directory. A run with [pulse.nml](pulse.nml) likewise passes its absolute path. The case files are read where they are and are not copied into the working directory. The expected values (the files under `golden/` and the values printed under `p_tiny_pass`) are produced by the Fortran reference `tools/reference_fortran/`, the earlier in-house model of §1 of the problem spec adapted to the settings of this spec (`spec/CONVENTIONS.md` §6). The tolerances below do not depend on this choice: the Fortran reference and the Python reference `tools/reference/swm_reference.py` agree to about `1e-16` absolute on every case.

| case file | profile | grid | steps | differs from the defaults of §5 by |
|---|---|---|---|---|
| `rest_<profile>.nml` | each | 4 × 3 | 2 | the `tiny` settings and `amplitude = 0.0` |
| `tiny_<profile>.nml` | each | 4 × 3 | 2 | `dy = 150000.0`, `x_c = 120000.0`, `y_c = 100000.0`, `radius = 250000.0`, `nu = 20000.0` |
| `mid_<profile>.nml` | each | 24 × 22 | 12 | grid and steps only |
| `base_<profile>.nml` | each | 42 × 42 | 600 | none (the baseline) |
| `errors/*.nml` | — | — | — | see `p_errors` |

`tiny` uses a non-square grid with unequal spacings and an off-center bump so that a swapped axis or neighbor is visible, and a diffusivity large enough that the diffusion terms change the result by more than the tolerance (the baseline `nu` changes `h` by about `2e-11` relative over a step, below the tolerance). Two steps are needed because `u = v = 0` initially: advection and Coriolis act only from the second step.

Tolerance, unless a test says otherwise: a value `q` matches `r` when `|q - r| <= atol + rtol |r|` with `rtol = 1e-10` and `atol = 1e-13` for `h`, `1e-14` for `u`, `v`, `1e-20` for `s`.

## 3. Tests
- `p_rest_pass` (*per profile*, `rest_<profile>.nml`): exit status 0; two records; every element of `h`, `u`, `v`, `s` is exactly `0`.
- `p_tiny_pass` (*per profile*, `tiny_<profile>.nml`): exit status 0; two records; every element of `h`, `u`, `v`, `s` of both records matches [golden/tiny_&lt;profile&gt;.csv](golden/). The file has one row per record and cell (`record,time,i,j,x,y,h,u,v,s`). For `centered2_euler` the values are, rounded to the shortest decimal that identifies the double,
<!-- BEGIN GENERATED: pulse_tiny_inline -->

Initial state (t = 0, not written):

| h | i=1 | i=2 | i=3 | i=4 |
|---|---|---|---|---|
| j=3 | 0.038189348853690255 | 0.04823002989992428 | 0.0437368855653223 | 0.02743539691112351 |
| j=2 | 0.07557069671319398 | 0.09543962050778089 | 0.08654839669823955 | 0.05429032233882325 |
| j=1 | 0.06674504794152489 | 0.08429354661752919 | 0.07644069908220862 | 0.047949937275527946 |

Record 1 (time = 1200.0 s):

| h | i=1 | i=2 | i=3 | i=4 |
|---|---|---|---|---|
| j=3 | 0.038257969853616215 | 0.0482839733668241 | 0.04378909521858172 | 0.027550857398733992 |
| j=2 | 0.07551802176872925 | 0.09530835011139967 | 0.08643586910092096 | 0.05438340628459394 |
| j=1 | 0.066721010685745 | 0.08420600478093951 | 0.07636706556432978 | 0.048048304270474525 |

Record 1 (time = 1200.0 s):

| u | i=1 | i=2 | i=3 | i=4 |
|---|---|---|---|---|
| j=3 | -0.0012235541255977383 | -0.00032641650535875826 | 0.0012235541255977383 | 0.00032641650535875826 |
| j=2 | -0.0024212205893316503 | -0.0006459267693500826 | 0.0024212205893316503 | 0.0006459267693500826 |
| j=1 | -0.0021384543393224193 | -0.0005704911435527165 | 0.0021384543393224193 | 0.0005704911435527165 |

Record 1 (time = 1200.0 s):

| v | i=1 | i=2 | i=3 | i=4 |
|---|---|---|---|---|
| j=3 | 0.0003462001941067549 | 0.00043722258206334725 | 0.0003964906113049989 | 0.00024871174872385953 |
| j=2 | 0.0011201429858388539 | 0.0014146491448748006 | 0.0012828594113014928 | 0.0008047156690583469 |
| j=1 | -0.001466343179945609 | -0.0018518717269381479 | -0.0016793500226064918 | -0.0010534274177822064 |

Record 1 (time = 1200.0 s):

| s | i=1 | i=2 | i=3 | i=4 |
|---|---|---|---|---|
| j=3 | 1.8611563782443123e-24 | -5.169878828456423e-26 | -1.8611563782443123e-24 | 5.169878828456423e-26 |
| j=2 | -1.6543612251060553e-24 | 4.1359030627651384e-25 | 1.6543612251060553e-24 | -4.1359030627651384e-25 |
| j=1 | 0 | 0 | 0 | 0 |

Record 2 (time = 2400.0 s):

| h | i=1 | i=2 | i=3 | i=4 |
|---|---|---|---|---|
| j=3 | 0.03833516198070164 | 0.04833665972941532 | 0.04384607816363104 | 0.027679297836475047 |
| j=2 | 0.07546669057496853 | 0.0951548764985505 | 0.08631513620680246 | 0.0544900923903778 |
| j=1 | 0.06670011562495254 | 0.0841013916645631 | 0.07628841979705311 | 0.048160185836133296 |

Record 2 (time = 2400.0 s):

| u | i=1 | i=2 | i=3 | i=4 |
|---|---|---|---|---|
| j=3 | -0.002409588531755255 | -0.0006126488345146611 | 0.002474549594976123 | 0.0006726638982084782 |
| j=2 | -0.004718071962599095 | -0.0011610391972348023 | 0.004928249673429467 | 0.0013552261700291398 |
| j=1 | -0.004383328330304401 | -0.0012971352747103895 | 0.004108114830127475 | 0.0010430079643479204 |

Record 2 (time = 2400.0 s):

| v | i=1 | i=2 | i=3 | i=4 |
|---|---|---|---|---|
| j=3 | 0.000797195150490168 | 0.0008995752458489344 | 0.0006828994245817701 | 0.0004684560565071288 |
| j=2 | 0.0024448257516358493 | 0.002874691666276767 | 0.0023440358546284725 | 0.0015515810643454966 |
| j=1 | -0.002736104024460069 | -0.0036392997572161803 | -0.003532852156876191 | -0.002155004275762147 |

Record 2 (time = 2400.0 s):

| s | i=1 | i=2 | i=3 | i=4 |
|---|---|---|---|---|
| j=3 | 1.0397838390600474e-09 | -1.178250379566988e-10 | 5.781868642976108e-10 | 1.6122059818127209e-09 |
| j=2 | 3.6420347825866056e-11 | -2.785570952355979e-09 | -1.1703355591518446e-09 | 1.7384297055016914e-09 |
| j=1 | 2.7346736220929944e-10 | -2.1557727863468053e-09 | -7.575228542409783e-10 | 1.7085330893450707e-09 |

<!-- END GENERATED: pulse_tiny_inline -->
- `p_mid_pass` (*per profile*, `mid_<profile>.nml`): exit status 0; twelve records; every value is finite; records 1, 6 and 12 match `golden/mid_<profile>.csv` element by element; for every record, `max |q|` and `sqrt(mean(q²))` of each of `h`, `u`, `v`, `s` match `golden/mid_<profile>_summary.csv` with `rtol = 1e-9` and the `atol` of that variable stated above (`1e-13` for `h`, `1e-14` for `u`, `v`, `1e-20` for `s`). A summary has the unit of its variable and takes that variable's `atol`; this absorbs `s` at record 1, which is zero in exact arithmetic (one step from rest gives a curl-free velocity) and holds only rounding noise of order `1e-25`.
- `p_base_pass` (*per profile*, `base_<profile>.nml`; for `centered2_euler` also with no argument and with `pulse.nml`): exit status 0; 600 records; `time(n) = n × 1200.0` exactly; every value is finite; at records 1, 100, 200, 300, 400, 500, 600 the summaries match `golden/base_<profile>_summary.csv` with `rtol = 1e-8` and the `atol` of each variable as in `p_mid_pass`. The three baseline runs of `centered2_euler` give byte-for-byte identical files.
- `p_netcdf_format_pass` (`tiny_centered2_euler.nml`): the file is NetCDF classic (CDF-1); its dimensions, variables, types, `units` and `long_name` attributes are exactly those of §8 (no other variable, dimension or variable attribute); `time` is the unlimited dimension; `x = [0, 100000, 200000, 300000]` and `y = [0, 150000, 300000]` exactly; the global attributes are exactly those of §8, with `problem_id = "pulse"`, `problem_version = "0.4.1"`, the profile and component IDs of `centered2_euler`, every other version `"0.2.0"`, and the numeric attributes equal to the values in effect: the value in the namelist file, or the default of §5 for a variable the file does not set.
- `p_selection_pass` (*per profile*, `tiny_<profile>.nml`): the global attributes `profile_id`, `space_id`, `time_id` name the profile and the components of its `deps.yaml`; every component version attribute satisfies the constraint of the profile's `deps.yaml` and of `pulse/deps.yaml`.
- `p_errors_xfail`: each run below ends with a nonzero exit status, writes the single line `pulse: error: <code>: ...` to standard error with the code shown, and leaves no file at its `output_path`; the working directory of the run stays empty (this also covers `config_not_found`, which has no `output_path`).

  | input | code |
  |---|---|
  | `pulse <cases>/tiny_centered2_euler.nml extra` | `usage` |
  | `pulse <cases>/does_not_exist.nml` | `config_not_found` |
  | `errors/read_error.nml`, `errors/no_group.nml` | `config_read_error` |
  | `errors/unknown_profile.nml` | `unknown_profile` |
  | `errors/version_mismatch.nml` | `profile_version_mismatch` |
  | `errors/invalid_nx.nml`, `invalid_ny`, `invalid_dx`, `invalid_dt`, `invalid_nsteps`, `invalid_depth`, `invalid_gravity`, `invalid_nu`, `invalid_radius`, `invalid_f_cor` | `invalid_parameter` |

- `p_serial_pass`: the executable of the baseline runs without an MPI launcher, and its dynamic dependencies (for example `ldd`) include no MPI or OpenMP runtime library.

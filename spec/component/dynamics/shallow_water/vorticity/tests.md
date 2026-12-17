# Tests: vorticity (L0)

[日本語](tests.ja.md) · English

## 0. Meta information
- `test_profile_id`: `vorticity_l0`
- `test_profile_version`: `0.2.0`
- `spec_ref`: `vorticity` `0.2.0`

## 1. Purpose
Verify the formula of §3 with velocities that are nonlinear in both indices and jump across the periodic seam (so that a swapped axis, a sign error, a one-sided difference or a missing factor 2 is visible), that a uniform flow has zero vorticity, and each guard of §4.

## 2. Inputs
All cases use `nx=4`, `ny=3`, `dx=2.0`, `dy=4.0` and the tables of `periodic__neighbors(4, 3)`.

- `l0_shear`: `u(i,j) = 0.5 j² + 0.1 i`, `v(i,j) = 0.25 i³ - 0.2 j`. The values are
<!-- BEGIN GENERATED: vort_inputs -->

| u | i=1 | i=2 | i=3 | i=4 |
|---|---|---|---|---|
| j=3 | 4.6 | 4.7 | 4.8 | 4.9 |
| j=2 | 2.1 | 2.2 | 2.3 | 2.4 |
| j=1 | 0.6 | 0.7 | 0.8 | 0.9 |

| v | i=1 | i=2 | i=3 | i=4 |
|---|---|---|---|---|
| j=3 | -0.3500000000000001 | 1.4 | 6.15 | 15.4 |
| j=2 | -0.15000000000000002 | 1.6 | 6.35 | 15.6 |
| j=1 | 0.04999999999999999 | 1.8 | 6.55 | 15.8 |

<!-- END GENERATED: vort_inputs -->
- `l0_uniform`: `u = 1.5`, `v = -0.5` everywhere.
- `l0_dy0`, `l0_ny2`: `l0_shear` with `dy=0.0`; with `ny=2`, `jn=js=[2,1]` and fields restricted to `j=1,2`.

Before the call every element of `s` holds `-999.0`.

## 3. Tests
- `l0_shear_formula_pass` (`l0_shear`): `guard_pass` is true and, with `atol = 1e-12`, `rtol = 1e-13`,
<!-- BEGIN GENERATED: vort_shear -->

| s | i=1 | i=2 | i=3 | i=4 |
|---|---|---|---|---|
| j=3 | -3.3125 | 1.8125 | 3.6875 | -1.4375 |
| j=2 | -4.0 | 1.125 | 3.0 | -2.125 |
| j=1 | -3.1875 | 1.9375 | 3.8125 | -1.3125 |

<!-- END GENERATED: vort_shear -->
- `l0_uniform_zero_pass` (`l0_uniform`): `guard_pass` is true and every element of `s` is exactly `0`.
- `l0_dy0_xfail`, `l0_ny2_xfail`: `guard_pass` is false.

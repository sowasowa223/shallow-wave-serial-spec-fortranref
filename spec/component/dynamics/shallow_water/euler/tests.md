# Tests: euler (L0)

[日本語](tests.ja.md) · English

## 0. Meta information
- `test_profile_id`: `euler_l0`
- `test_profile_version`: `0.2.0`
- `spec_ref`: `euler` `0.2.0`

## 1. Purpose
Verify the update of §3 with distinct values for each variable (so that a variable paired with the wrong tendency is visible), the amplification factor `1 + z` on the test equation, and each guard of §4.

## 2. Inputs
- `l0_general`: `nx=3`, `ny=2`, `dt=1200.0`, `h(i,j) = 0.01 i - 0.02 j`, `u(i,j) = 0.1 j`, `v(i,j) = -0.05 i j`, `rh(i,j) = 1.0e-6 i j`, `ru(i,j) = -2.0e-6 i`, `rv(i,j) = 3.0e-6 j`. The values are
<!-- BEGIN GENERATED: time_inputs -->

| h | i=1 | i=2 | i=3 |
|---|---|---|---|
| j=2 | -0.03 | -0.02 | -0.010000000000000002 |
| j=1 | -0.01 | 0 | 0.009999999999999998 |

| u | i=1 | i=2 | i=3 |
|---|---|---|---|
| j=2 | 0.2 | 0.2 | 0.2 |
| j=1 | 0.1 | 0.1 | 0.1 |

| v | i=1 | i=2 | i=3 |
|---|---|---|---|
| j=2 | -0.1 | -0.2 | -0.30000000000000004 |
| j=1 | -0.05 | -0.1 | -0.15000000000000002 |

| rh | i=1 | i=2 | i=3 |
|---|---|---|---|
| j=2 | 2e-06 | 4e-06 | 6e-06 |
| j=1 | 1e-06 | 2e-06 | 3e-06 |

| ru | i=1 | i=2 | i=3 |
|---|---|---|---|
| j=2 | -2e-06 | -4e-06 | -6e-06 |
| j=1 | -2e-06 | -4e-06 | -6e-06 |

| rv | i=1 | i=2 | i=3 |
|---|---|---|---|
| j=2 | 6e-06 | 6e-06 | 6e-06 |
| j=1 | 3e-06 | 3e-06 | 3e-06 |

<!-- END GENERATED: time_inputs -->
- `l0_linear`: `nx=2`, `ny=1`, `dt=0.5`, `h = [1.0, -2.0]`, `u = [0.25, 4.0]`, `v = [3.0, -0.5]` (listed by `i`), and the right-hand side `R = λQ` with `λ = -0.4`, that is `rh = [-0.4, 0.8]`, `ru = [-0.1, -1.6]`, `rv = [-1.2, 0.2]`. Then `z = λ dt = -0.2`.
- `l0_dt0`, `l0_dt_negative`, `l0_nx0`: `l0_general` with, respectively, `dt=0.0`, `dt=-1200.0`, `nx=0` (zero-size arrays).

Before the call every element of the outputs holds `-999.0`.

## 3. Tests
- `l0_general_update_pass` (`l0_general`): `guard_pass` is true and, with `atol = 1e-15`, `rtol = 1e-14`,
<!-- BEGIN GENERATED: euler_general -->

| h_new | i=1 | i=2 | i=3 |
|---|---|---|---|
| j=2 | -0.0276 | -0.015200000000000002 | -0.002800000000000002 |
| j=1 | -0.0088 | 0.0024 | 0.013599999999999998 |

| u_new | i=1 | i=2 | i=3 |
|---|---|---|---|
| j=2 | 0.1976 | 0.1952 | 0.1928 |
| j=1 | 0.0976 | 0.0952 | 0.09280000000000001 |

| v_new | i=1 | i=2 | i=3 |
|---|---|---|---|
| j=2 | -0.09280000000000001 | -0.1928 | -0.29280000000000006 |
| j=1 | -0.046400000000000004 | -0.0964 | -0.14640000000000003 |

<!-- END GENERATED: euler_general -->
- `l0_amplification_pass` (`l0_linear`): `guard_pass` is true and each new value equals `(1 + z) q = 0.8 q` of the corresponding old value, with `atol = 1e-15`, `rtol = 1e-14`.
- `l0_dt0_xfail`, `l0_dt_negative_xfail`, `l0_nx0_xfail`: `guard_pass` is false.

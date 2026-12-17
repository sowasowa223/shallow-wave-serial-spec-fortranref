# Tests: periodic (L0)

[日本語](tests.ja.md) · English

## 0. Meta information
- `test_profile_id`: `periodic_l0`
- `test_profile_version`: `0.2.0`
- `spec_ref`: `periodic` `0.2.0`

## 1. Purpose
Verify the four tables on a rectangular grid (so that an exchange of `nx` and `ny` is visible), on the smallest valid grid, and the guard at each boundary of §4.

## 2. Cases
| case | `nx` | `ny` | expected |
|---|---|---|---|
| `l0_basic` | 5 | 3 | `pass` |
| `l0_min` | 3 | 3 | `pass` |
| `l0_nx2` | 2 | 3 | `xfail` |
| `l0_ny2` | 5 | 2 | `xfail` |

Before the call every element of the output tables holds `-999`, so an entry the operation does not write fails the judgment.

## 3. Tests
- `l0_basic_tables_pass` (`l0_basic`): `guard_pass` is true and the tables equal, exactly,
<!-- BEGIN GENERATED: periodic_basic -->

- `ie` = [2, 3, 4, 5, 1]
- `iw` = [5, 1, 2, 3, 4]
- `jn` = [2, 3, 1]
- `js` = [3, 1, 2]

<!-- END GENERATED: periodic_basic -->
- `l0_min_tables_pass` (`l0_min`): `guard_pass` is true and the tables equal, exactly,
<!-- BEGIN GENERATED: periodic_min -->

- `ie` = [2, 3, 1]
- `iw` = [3, 1, 2]
- `jn` = [2, 3, 1]
- `js` = [3, 1, 2]

<!-- END GENERATED: periodic_min -->
- `l0_small_nx_xfail` (`l0_nx2`): `guard_pass` is false.
- `l0_small_ny_xfail` (`l0_ny2`): `guard_pass` is false.

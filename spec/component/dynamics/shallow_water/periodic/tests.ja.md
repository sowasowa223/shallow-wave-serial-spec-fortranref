# 試験: periodic (L0)

日本語 · [English](tests.md)

## 0. メタ情報
- `test_profile_id`: `periodic_l0`
- `test_profile_version`: `0.2.0`
- `spec_ref`: `periodic` `0.2.0`

## 1. 目的
4 つの表を、長方形の格子（`nx` と `ny` の取り違えが見えるようにするため）および最小の有効な格子で検証し、さらに §4 の各境界におけるガードを検証する。

## 2. ケース
| ケース | `nx` | `ny` | 期待値 |
|---|---|---|---|
| `l0_basic` | 5 | 3 | `pass` |
| `l0_min` | 3 | 3 | `pass` |
| `l0_nx2` | 2 | 3 | `xfail` |
| `l0_ny2` | 5 | 2 | `xfail` |

呼び出し前に出力表のすべての要素には `-999` を入れておく。したがって、演算が書き込まない要素があれば判定は不合格となる。

## 3. 試験
- `l0_basic_tables_pass`（`l0_basic`）: `guard_pass` が真であり、表が次と厳密に等しい。
<!-- BEGIN GENERATED: periodic_basic -->

- `ie` = [2, 3, 4, 5, 1]
- `iw` = [5, 1, 2, 3, 4]
- `jn` = [2, 3, 1]
- `js` = [3, 1, 2]

<!-- END GENERATED: periodic_basic -->
- `l0_min_tables_pass`（`l0_min`）: `guard_pass` が真であり、表が次と厳密に等しい。
<!-- BEGIN GENERATED: periodic_min -->

- `ie` = [2, 3, 1]
- `iw` = [3, 1, 2]
- `jn` = [2, 3, 1]
- `js` = [3, 1, 2]

<!-- END GENERATED: periodic_min -->
- `l0_small_nx_xfail`（`l0_nx2`）: `guard_pass` が偽である。
- `l0_small_ny_xfail`（`l0_ny2`）: `guard_pass` が偽である。

# 仕様の規約

日本語 · [English](CONVENTIONS.md)

`spec_version=0.2.1`

この文書は、本リポジトリのすべての `controlled_spec.md`、`tests.md` および `deps.yaml` が従う規則を定める。これに矛盾する仕様は誤りである。矛盾を見つけた実装者は、いずれかを選ぶのではなく、それを報告する。

## 1. 正本の言語

英語の文書(`*.md`)が正本である。日本語の文書(`*.ja.md`)はその翻訳であり、すべての ID、式、数値および構造化ブロックを英語版と共有する。両者が食い違う場合は英語の本文が優先し、その食い違いは日本語の本文の欠陥である。

## 2. 仕様の種類と配置

| `spec_kind` | ディレクトリ | ファイル | 役割 |
|---|---|---|---|
| `component` | `spec/component/dynamics/shallow_water/<id>/` | `controlled_spec.md`, `tests.md`, `deps.yaml` | 公開シグネチャが固定された、再利用可能な一つの演算 |
| `profile` | `spec/profile/dynamics/shallow_water/<id>/` | `controlled_spec.md`, `deps.yaml` | 部品を選択し、その版を制約する。コードを公開せず、テストをもたない |
| `problem` | `spec/problem/shallow_water/<id>/` | `controlled_spec.md`, `tests.md`, `deps.yaml`, `golden/`, `<id>.nml` | 実行可能な実験:設定、部品の組み合わせ、出力 |
| target | `spec/targets/<id>.yaml` | — | 実装環境(言語、ライブラリ、ビルド)。物理は含まない |

`spec/registry/spec_catalog.yaml` は、すべての仕様をその種類、版およびパスとともに列挙する。

境界規則(spec2science による):

- `component` は事例の設定(格子数、ステップ数、実験パラメータ)を記述しない。
- `profile` は方程式を導入しない。部品を選択するだけである。
- `problem` は部品の式を再記述しない。部品を ID で参照する。
- `tests.md` は離散化を定義しない。入力と判定を記述する。

## 3. 配列、添字および格子

- すべての場は、内部セルのみを保持する形状 `(nx, ny)` の倍精度(`float64`)配列である。ハローセルやゴーストセルはない。
- 添字は 1 始まりである:セル `(i, j)` は `i = 1..nx`、`j = 1..ny` をとる。その座標は `x = (i-1) dx`、`y = (j-1) dy` である。周期の端点は重複させない。
- `i` は東に向かって、`j` は北に向かって増加する。「東の隣接」は添字 `ie(i)`、「西」は `iw(i)`、「北」は `jn(j)`、「南」は `js(j)` を意味し、いずれも `periodic` 部品が公開するものである。
- Fortran の束縛では、`(nx, ny)` は宣言形状 `(1:nx, 1:ny)` である。NetCDF(C の順序)では同じ配列が `(y, x)` として現れる。

## 4. 公開インターフェースブロック

各部品の §5.1 は、spec2science の言語中立な語彙による YAML ブロックを含む:

- `module_parameters`:シグネチャが用いる名前付き定数(`dp: float64`)。
- `procedures`:それぞれ `kind`(`subroutine`)、`name` および `args` をもつ。
- 各引数:`name`、`rank`(スカラーは 0)、`intent`(`in` / `out`)、`spec.type`(`real` / `integer` / `logical`)、`spec.kind`(実数は `dp`。整数と論理型は既定の種別をとる)、および配列の場合は `dims`(次元ごとに一つの寸法式)。

手続き名は `<spec_id>__<operation>` である。生成されるソースは、まさにこれらの名前を、まさにこれらの引数名、順序、型、ランク、形状および intent で公開しなければならず、ブロックが宣言していない手続き接頭辞を付け加えてはならない。Fortran の束縛は次のとおりである:`iso_fortran_env` からの `integer, parameter :: dp = real64`。`real`/`dp` には `real(dp)`。列挙された `dims` をもつ明示形状の仮引数配列。既定の `integer` と `logical`。部品ごとに `<spec_id>_mod` という名前の一つのモジュール。このモジュールは、ブロックの手続きとその `module_parameters` の定数(`dp` など)のみを公開し、他の名前は公開しない。

すべての演算は最後の引数として `logical, intent(out) :: guard_pass` をもつ。これは、入力が部品の §4 を満たすとき `.true.`、そうでないとき `.false.` である。`.false.` のとき、演算はプログラムを停止させずに戻り、他の `intent(out)` 引数の値は未規定である。いかなる演算も、出力の印字、ファイルの読み込み、呼び出し間での状態の保持、`intent(in)` 引数の変更を行わない。

## 5. 版と互換性

- 版は `MAJOR.MINOR.PATCH` である。`MAJOR` が `0` の間は、`MINOR` の変更は互換性を破り、`PATCH` の変更は破らない。
- 式、シグネチャ、ガード、テスト入力または判定の変更は、それを含む仕様の新しい版を公開する。文言のみの変更は新しい `PATCH` を公開する。
- 版の制約は `">=A <B"` と書き、版 `V` について `A <= V < B` のとき成り立つ。比較は三つの整数を順に比べて行う。
- プロファイルの `deps.yaml` は、それが選択する各部品を制約する。問題の `deps.yaml` は、既定で採用するプロファイルと、直接用いる各部品を制約する。
- 実行ファイルは実行時に、厳密な ID と厳密な版によって一つのプロファイルを選択する(問題の仕様を参照)。他のプロファイルや版で代替することは決してない。

## 6. テスト

- `tests.md` はその事例に名前を付け、すべての入力を閉じた式または明示的な値で記述する。実装者に選択を委ねるものは何もない。閉じた式は書かれた順序で倍精度で評価する。その値が併せて印字されている場合は、印字された値が正である。
- `tests.md` 中の `<!-- BEGIN GENERATED -->` マーカーの間に印字された期待値、および `golden/` 以下のファイルは、独立した参照実装 `tools/reference/swm_reference.py` から `tools/reference/make_golden.py` によって生成される。ただし、`pulse` 問題の期待値は、Fortran 参照実装 `tools/reference_fortran/` から生成される(`pulse` の `tests.md` §2 を参照)。これらは仕様の一部である。手で編集してはならない。CI がこれらを再生成して比較する。
- テストが別に定めない限り、実数値 `q` は、テストが記述する `atol` と `rtol` について `|q - r| <= atol + rtol |r|` のとき、その期待値 `r` に一致する。
- `expected_outcome: pass` は、`guard_pass` が真であり、かつすべての判定が成り立つことを意味する。`expected_outcome: xfail` は、演算が入力を拒否すること、すなわち `guard_pass` が偽であることを意味する。
- markdown の表における配列は、最も北の行(`j = ny`)を先頭に、`i` が右に向かって増加するように印字する。

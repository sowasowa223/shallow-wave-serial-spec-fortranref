# Controlled Spec: 周期的な水面パルス(問題の仕様)

日本語 · [English](controlled_spec.md)

## 0. メタ情報
- `spec_id`: `pulse`
- `spec_version`: `0.4.1`
- `status`: `controlled_draft`
- `spec_kind`: `problem`
- `domain`: `dynamics`
- `family`: `shallow_water`

## 1. 問題の定義
単一プロセス・単一スレッドのモデルが、平坦な二重周期平面上で、静止した局在する初期の盛り上がりから水面変位 `h` と水平速度 `u`、`v` を時間発展させ、各ステップを NetCDF ファイルに書き出す。連続方程式系は
$$
\partial_t h = -u\,\partial_x h - v\,\partial_y h - H(\partial_x u + \partial_y v) + \nu\nabla^2 h
$$
$$
\partial_t u = -u\,\partial_x u - v\,\partial_y u - g\,\partial_x h + f v + \nu\nabla^2 u
$$
$$
\partial_t v = -u\,\partial_x v - v\,\partial_y v - g\,\partial_y h - f u + \nu\nabla^2 v
$$
であり、基準水深 `H`、重力加速度 `g`、コリオリパラメータ `f` および拡散係数 `ν` は定数である。連続の式は線形化されている(発散の係数は `H`)が、移流は保持する。これが意図したモデルである。その離散形は、プロファイルが選択する部品(§4)によって定義される。本仕様はそれを再記述しない。

由来:基準設定の数値的な選択(中心差分、前進オイラー、§6 の初期の盛り上がり)は、以前の社内の浅水波モデルに従う。本仕様は自己完結している。そのモデルのコードは不要であり、本仕様が未決のまま残す問題を解決するために参照してはならない。そのような問題は本仕様の欠陥である。

## 2. 変数、座標および単位
| 名前 | 意味 | 単位 |
|---|---|---|
| `h` | 静止状態からの水面変位 | m |
| `u`, `v` | 東向き、北向きの速度 | m/s |
| `s` | 相対渦度 `∂v/∂x - ∂u/∂y`(診断量) | 1/s |
| `x`, `y` | セルの座標、`x = (i-1) dx`、`y = (j-1) dy` | m |
| `time` | ステップ `n` の終了時の時刻、`n dt` | s |

すべての場は 1 始まりの添字をもつ `float64` 配列 `(nx, ny)` である(`spec/CONVENTIONS.md` §3)。

## 3. 領域と境界
領域は `[0, nx dx) × [0, ny dy)` であり、両方向に周期的で、端点は重複させない。境界は、初期化時に一度だけ計算する `periodic__neighbors` の隣接表を通してのみ適用する。

## 4. 採用するプロファイルと部品
- プロファイルは実行時に `profile_id` と `profile_version` によって選択する(§5)。選択可能なプロファイルは `centered2_euler`(版 `0.2.0`)のみである。これが [deps.yaml](deps.yaml) に記録されている既定であり、すべての実装がこれを実装する。
- 選択されたプロファイルは、`primitive_rhs`、`periodic`、空間の部品および時間の部品を供給する(各プロファイルの `deps.yaml`)。本問題はこれに加えて `vorticity` を直接用い、これはすべてのプロファイルで共通である([deps.yaml](deps.yaml))。

## 5. 実行時の設定
実行ファイルは `pulse [config_path]` として起動する。
- 引数がない場合、ファイルを読まずに基準設定を実行する:すべての変数は下記の既定値をとる。
- 引数が一つの場合、そのファイルから Fortran の namelist グループ `&pulse_config` を読む。グループにない変数は既定値を保つ。
- 引数が二つ以上の場合はエラー `usage` である。
- ファイルはグループ `&pulse_config` を含まなければならない。これを含まないファイル(たとえば空のファイルや、別のグループだけを含むファイル)はエラー `config_read_error` である。存在するが読み取りのために開けないファイルも同様である。

| 変数 | 型 | 既定値 | 制約 |
|---|---|---|---|
| `profile_id` | character(len=64) | `'centered2_euler'` | §4 のいずれか |
| `profile_version` | character(len=16) | `'0.2.0'` | §4 における `profile_id` の版に等しい |
| `nx`, `ny` | integer | `42`, `42` | `>= 3` |
| `dx`, `dy` | real(dp) [m] | `100000.0`, `100000.0` | `> 0` |
| `dt` | real(dp) [s] | `1200.0` | `> 0` |
| `nsteps` | integer | `600` | `>= 1` |
| `depth_ref` (`H`) | real(dp) [m] | `0.6` | `> 0` |
| `gravity` (`g`) | real(dp) [m/s²] | `9.80665` | `> 0` |
| `nu` (`ν`) | real(dp) [m²/s] | `0.0002` | `>= 0` |
| `f_cor` (`f`) | real(dp) [1/s] | `7.29e-5` | 有限 |
| `x_c`, `y_c` | real(dp) [m] | `2000000.0`, `2000000.0` | 有限 |
| `radius` | real(dp) [m] | `400000.0` | `> 0` |
| `amplitude` | real(dp) [m] | `0.1` | 有限 |
| `output_path` | character(len=256) | `'OUTPUT.nc'` | — |

実数の変数に対する制約は、それを満たす有限の値についてのみ成り立つ。NaN と ±Infinity はこの表のすべての制約を満たさない(これは有限のパラメータを要求する `primitive_rhs` §4 と整合する)。制約はこの表の行の順に検査し、最初に満たさなかった変数を `invalid_parameter`(§9)で報告する。

`f_cor = 7.29e-5` は `Ω = 7.29e-5 s⁻¹` としたときの値 `2 Ω sin(π/6)` であり、すべての実装が同じ倍精度値を用いるように十進リテラルで書いている。[pulse.nml](pulse.nml) は既定値を明示的に列挙している。これを用いた実行は、引数なしの実行と同一である。

## 6. 初期状態
`t = 0` において `u = v = 0` であり、
$$
h(x, y) = A\,B(x; x_c)\,B(y; y_c),\qquad
B(z; z_c)=\begin{cases}\cos^2 r & r<1\\ 0 & r\ge 1\end{cases},\qquad r=\frac{|z-z_c|}{R}
$$
である。ここで `A = amplitude`、`R = radius` であり、`cos` の引数はラジアンである。次の二つの性質は意図したものであり、保持しなければならない:
- **盛り上がりは `r = 1` で不連続である**:ピークの `cos²(1) ≈ 0.292` から `0` に落ちる。これは元のモデルを再現するものであり、`cos²(π r / 2)` ではない。
- **距離 `|z - z_c|` は周期的ではない。** 盛り上がりがある方向の最初または最後のセルに達するとき(たとえば `|(nx-1) dx - x_c| < R`)、盛り上がりは領域の端で切断され、場は周期境界の継ぎ目をまたいで跳ぶ。これは `mid` テスト事例(`nx = 24`:最後の列は `r = 0.75`、最初の列は `r = 5`)で起こり、意図したものである。初期状態は周期的に折り返さない。

倍精度で、次の順序で評価する:`r = abs(z - z_c) / R`。`c = cos(r)`。`r < 1` ならば `B = c * c`、そうでなければ `B = 0`。最後に `h = A * (B(x; x_c) * B(y; y_c))`。

初期状態は出力に書き出さない。

## 7. 積分アルゴリズムと追跡可能性
初期化は次の順序で行う:コマンドラインを解析する。設定を読む。プロファイルを解決して検査する。§5 のパラメータを検査する(§9 のすべてのエラーはここで、出力ファイルの作成前に検出する)。隣接表を計算する。初期状態を設定する。出力ファイルを作成する(§8)。`periodic__neighbors` は §5 を満たすすべての格子を受け付ける。それでも `guard_pass` 偽を返した場合はエラー `component_guard_failed` であり、出力ファイルの作成前に検出する。

段の状態 `Q = (h, u, v)` の右辺:選択された空間の部品で `ah = A(h)`、`au = A(u)`、`av = A(v)` を求める。いずれも `Q` の `u`、`v` を用いて呼び出す。次に `primitive_rhs__evaluate(Q, ah, au, av)` を求める。

各ステップ `n = 1..nsteps` は、選択された時間の部品(`euler` §3)の段の手順をこの右辺で実行し、次に新しい状態から `s = vorticity__diagnose(u, v)` を診断し、次に `time = n dt`(`real(n) * dt` として計算する)でレコード `n` を書き出す。実行中に部品が `guard_pass` 偽を返すことは、エラー `component_guard_failed` である。

出力は大域属性として、問題、選択されたプロファイルおよび用いたすべての部品を、その版とともに保持する(§8)。

## 8. 出力ファイル
`output_path` を NetCDF classic 形式(CDF-1、`nf90_create(path, NF90_CLOBBER, ...)` が作成するもの)で作成する(既存のファイルは置き換える)。

次元は、この定義順序で:`time`(無制限)、`y` = `ny`、`x` = `nx`。変数と属性を定義する順序は定めない。

| 変数 | 次元(CDL の順序) | 型 | `units` | `long_name` |
|---|---|---|---|---|
| `x` | `(x)` | double | `m` | `x coordinate` |
| `y` | `(y)` | double | `m` | `y coordinate` |
| `time` | `(time)` | double | `s` | `time since start` |
| `h` | `(time, y, x)` | double | `m` | `surface displacement` |
| `u` | `(time, y, x)` | double | `m s-1` | `eastward velocity` |
| `v` | `(time, y, x)` | double | `m s-1` | `northward velocity` |
| `s` | `(time, y, x)` | double | `s-1` | `relative vorticity` |

`x(i) = (i-1) dx`、`y(j) = (j-1) dy`。CDL の順序での要素 `h(n, j, i)` は、ステップ `n` の後のセル `(i, j)` の値である。netcdf-fortran を用いる Fortran では、配列 `h(1:nx, 1:ny)` を `start = [1, 1, n]`、`count = [nx, ny, 1]` で書き出す。

大域属性:
- テキスト:`title = "pulse"`、`problem_id`、`problem_version`、`profile_id`、`profile_version`、`rhs_id`、`rhs_version`、`boundary_id`、`boundary_version`、`space_id`、`space_version`、`time_id`、`time_version`、`vorticity_id`、`vorticity_version`(本仕様、選択されたプロファイルおよび各部品の ID と版);
- 整数:`nx`、`ny`、`nsteps`;
- 倍精度:`dx`、`dy`、`dt`、`depth_ref`、`gravity`、`nu`、`f_cor`、`x_c`、`y_c`、`radius`、`amplitude`。

各レコードはそのステップの完了後に書き出し、各レコードの後にファイルを同期する(`nf90_sync`)。これにより、途中で停止した実行でも、完了したすべてのレコードが読み取り可能なまま残る。ファイルは実行の終了時に閉じる。レコードはちょうど `nsteps` 個である。

## 9. エラーと終了ステータス
エラー時、プログラムは標準エラーに 1 行 `pulse: error: <code>: <detail>` を書き出し、0 でない終了ステータスで終了する。`component_guard_failed` と `output_error` を除くすべてのエラーは出力ファイルの作成前に検出する。それらの場合、`output_path` は作成も変更もされない。

標準エラーへの出力はこの 1 行のみである。Fortran の `STOP` と `ERROR STOP` は独自の文字列をそこに書き出すことがある(gfortran はそうする)。そのため実装は、たとえば `ISO_C_BINDING` を通じて C ライブラリ関数 `exit` を 0 でない状態で呼び出す(`bind(C, name="exit")`)など、他の方法でプログラムを終了してよい。これは Fortran 2008 の相互運用であり、実行環境で許される。

コードは、次の順序で検査する:

| コード | 条件 |
|---|---|
| `usage` | コマンドライン引数が二つ以上ある |
| `config_not_found` | `config_path` が存在しない |
| `config_read_error` | ファイルを開けない、または namelist を読めない(`&pulse_config` グループがない、構文エラー、未知の変数、型の誤り) |
| `unknown_profile` | `profile_id` が §4 のいずれでもない |
| `profile_version_mismatch` | `profile_version` が §4 における `profile_id` の版ではない |
| `invalid_parameter` | §5 の制約が満たされない(詳細に最初に満たさなかった変数名を示す) |
| `component_guard_failed` | 部品が `guard_pass` 偽を返した(初期化中または実行中、§7) |
| `output_error` | NetCDF の呼び出しが失敗した |

成功時の終了ステータスは `0` であり、標準エラーには何も書き出さない。

## 10. 禁止事項
- プロファイルや版の自動的な代替を禁止し、§5 の設定以外の場所で選択を変更することを禁止する。
- ここまたは主プログラムで部品の式を再記述することを禁止する。ステップは §7 の公開された演算を呼び出す。
- 選択された部品が定義していない減衰、フィルタリングまたは制限を禁止する。`centered2_euler` プロファイルで述べる増大を抑えるためのものも含む。
- MPI、OpenMP その他の並列ランタイムを禁止する:実行ファイルはランチャーなしに一つのプロセスとして実行する。
- 初期状態、および §8 のもの以外のレコードを書き出すことを禁止する。

## 11. テストの参照
このディレクトリの `tests.md`、`test_profile_version` `0.4.1`。その事例は `cases/` 以下の namelist ファイルであり、期待値は `golden/` 以下にある。

# Controlled Spec: 原始変数による浅水波の右辺（部品仕様）

日本語 · [English](controlled_spec.md)

## 0. メタ情報
- `spec_id`: `primitive_rhs`
- `spec_version`: `0.2.0`
- `status`: `controlled_draft`
- `spec_kind`: `component`
- `domain`: `dynamics`
- `family`: `shallow_water`

## 1. 責務と範囲
この `component` は、選択された空間演算子がすでに計算した移流傾向を受け取り、平坦な底をもつ浅水波モデルの予報変数 `Q = (h, u, v)` の時間微分を原始変数で評価する。圧力勾配項・発散項・コリオリ項・拡散項はこの部品が受け持つ。移流は計算せず（空間部品が計算する）、時間を進めず（時間部品が進める）、境界を適用しない（隣接点へは `periodic` の表を通じて参照する）。

物理的な意味：`h` [m] は静止水面からの水面変位、`depth_ref`（`H`）[m] は一定の基準水深、`u`, `v` [m/s] は水平速度である。連続の式は線形化されており、発散項の係数は `H + h` ではなく `H`、移流項は `A(h)` である。これは意図したモデルであり、修正すべき近似ではない。

## 2. 入出力の取り決め
入力：`nx`, `ny`；`dx`, `dy` [m]；`depth_ref` [m]、`gravity` [m/s²]、`f_cor` [1/s]、`nu` [m²/s]；隣接表 `ie`, `iw`, `jn`, `js`；段の状態 `h` [m]、`u`, `v` [m/s]；同じ段の状態における `h`, `u`, `v` の移流傾向 `ah` [m/s]、`au`, `av` [m/s²]。出力：`rh` [m/s]、`ru`, `rv` [m/s²] および `guard_pass`。すべての場は `nx` × `ny` である。

右辺は時刻に依存しないため、段の時刻は渡さない。

**公開シグネチャ。** 公開引数は、この順序で厳密に次のとおりである：`nx`, `ny`, `dx`, `dy`, `depth_ref`, `gravity`, `f_cor`, `nu`, `ie`, `iw`, `jn`, `js`, `h`, `u`, `v`, `ah`, `au`, `av`, `rh`, `ru`, `rv`, `guard_pass`（§5.1）。

## 3. 演算の定義
公開演算は `primitive_rhs__evaluate` である。`periodic` の隣接表を用いて、任意の場 `q` に対しセル `(i, j)` で次を定義する。
$$
D_x q=\frac{q_{ie(i),j}-q_{iw(i),j}}{2\,dx},\qquad
D_y q=\frac{q_{i,jn(j)}-q_{i,js(j)}}{2\,dy}
$$
$$
L q=\frac{q_{ie(i),j}-2q_{i,j}+q_{iw(i),j}}{dx^2}+\frac{q_{i,jn(j)}-2q_{i,j}+q_{i,js(j)}}{dy^2}
$$
このとき、各セルで
$$
rh=ah-H\,(D_x u+D_y v)+\nu\,L h
$$
$$
ru=au-g\,D_x h+f\,v+\nu\,L u
$$
$$
rv=av-g\,D_y h-f\,u+\nu\,L v
$$
とする。ここで `H = depth_ref`、`g = gravity`、`f = f_cor`、`ν = nu` である。すべての項は同じ段の状態を用いる。

## 4. 失敗条件と制約
`guard_pass` を偽とする不正な入力：`nx<3`、`ny<3`、`dx<=0`、`dy<=0`、`depth_ref<=0`、`gravity<=0`、`nu<0`、または隣接表のいずれかの要素が範囲外である場合（`centered2` §4 と同じ）。`f_cor` はゼロや負の値を含め、任意の有限値をとってよい。

## 5. 公開 API と互換性
公開演算は `primitive_rhs__evaluate` のみである。§5.1 の変更はすべて新しい `MINOR` 版として公開する。

### 5.1 正準インターフェースブロック
```yaml
module_parameters:
- {name: dp, value: float64}
types: []
procedures:
- kind: subroutine
  name: primitive_rhs__evaluate
  args:
  - {name: nx, rank: 0, intent: in, spec: {type: integer}}
  - {name: ny, rank: 0, intent: in, spec: {type: integer}}
  - {name: dx, rank: 0, intent: in, spec: {type: real, kind: dp}}
  - {name: dy, rank: 0, intent: in, spec: {type: real, kind: dp}}
  - {name: depth_ref, rank: 0, intent: in, spec: {type: real, kind: dp}}
  - {name: gravity, rank: 0, intent: in, spec: {type: real, kind: dp}}
  - {name: f_cor, rank: 0, intent: in, spec: {type: real, kind: dp}}
  - {name: nu, rank: 0, intent: in, spec: {type: real, kind: dp}}
  - {name: ie, rank: 1, intent: in, spec: {type: integer}, dims: [nx]}
  - {name: iw, rank: 1, intent: in, spec: {type: integer}, dims: [nx]}
  - {name: jn, rank: 1, intent: in, spec: {type: integer}, dims: [ny]}
  - {name: js, rank: 1, intent: in, spec: {type: integer}, dims: [ny]}
  - {name: h, rank: 2, intent: in, spec: {type: real, kind: dp}, dims: [nx, ny]}
  - {name: u, rank: 2, intent: in, spec: {type: real, kind: dp}, dims: [nx, ny]}
  - {name: v, rank: 2, intent: in, spec: {type: real, kind: dp}, dims: [nx, ny]}
  - {name: ah, rank: 2, intent: in, spec: {type: real, kind: dp}, dims: [nx, ny]}
  - {name: au, rank: 2, intent: in, spec: {type: real, kind: dp}, dims: [nx, ny]}
  - {name: av, rank: 2, intent: in, spec: {type: real, kind: dp}, dims: [nx, ny]}
  - {name: rh, rank: 2, intent: out, spec: {type: real, kind: dp}, dims: [nx, ny]}
  - {name: ru, rank: 2, intent: out, spec: {type: real, kind: dp}, dims: [nx, ny]}
  - {name: rv, rank: 2, intent: out, spec: {type: real, kind: dp}, dims: [nx, ny]}
  - {name: guard_pass, rank: 0, intent: out, spec: {type: logical}}
```

## 6. 禁止事項
- ここで移流を計算すること（入力 `ah`, `au`, `av` は与えられたまま加える）、およびここから空間部品を呼び出すことを禁止する。
- ここで時間更新（`Q + dt R`）を行うことを禁止する。この演算は微分のみを返す。
- 発散項での `H + h` の使用、フラックス形式、およびいずれかの項の陰的な扱いを禁止する。
- `h`, `u`, `v` および移流入力を変更することを禁止する。

## 7. 追跡可能性
実行プログラムは、出力に `rhs_id=primitive_rhs` と `rhs_version`（この版）を記録する（問題 `pulse` §7）。

## 8. 試験の参照
このディレクトリの `tests.md`、`test_profile_version` `0.2.0`。

# 管理仕様: 2 次精度中心差分移流（部品仕様）

日本語 · [English](controlled_spec.md)

## 0. メタ情報
- `spec_id`: `centered2`
- `spec_version`: `0.2.0`
- `status`: `controlled_draft`
- `spec_kind`: `component`
- `domain`: `dynamics`
- `family`: `shallow_water`

## 1. 責務と範囲
この `component` は、1 つのスカラー場 `q` の移流項 `A(q) = -u ∂q/∂x - v ∂q/∂y` を、すべての内部セルにおいて 2 次精度中心差分によって評価する。これは `profile` によって選択される交換可能な空間演算子の 1 つであり、すべての空間演算子は同一のシグネチャ（§5.1）をそれぞれ固有の名前で公開する。この部品は移流のみを計算する。圧力勾配、発散、コリオリ項および拡散は `primitive_rhs` に属する。隣接点には `periodic` の表を通じてのみ到達する。

## 2. 入出力契約
入力: 格子の大きさ `nx`, `ny`、格子間隔 `dx`, `dy` [m]、`periodic__neighbors` が公開する隣接表 `ie`, `iw`（長さ `nx`）および `jn`, `js`（長さ `ny`）、速度 `u`, `v` [m/s] および移流される場 `q`（いずれも `nx` × `ny`）。出力: 移流傾向 `a`（`nx` × `ny`、単位は `q` の単位毎秒）および `guard_pass`。

**公開シグネチャ。** 公開される引数は、正確に次のとおりであり、この順序に従う: `nx`, `ny`, `dx`, `dy`, `ie`, `iw`, `jn`, `js`, `u`, `v`, `q`, `a`, `guard_pass`（§5.1）。`a` は独立した出力配列である。演算は自らが書き込んだセルを読むことはなく、呼び出し側は同じ配列を `q` としても `u`（または `v`）としても渡してよい。

## 3. 演算の定義
公開される演算は `centered2__advect` である。すべてのセル `(i, j)`, `i=1..nx`, `j=1..ny` について、
$$
a_{i,j}=-u_{i,j}\,\frac{q_{ie(i),j}-q_{iw(i),j}}{2\,dx}-v_{i,j}\,\frac{q_{i,jn(j)}-q_{i,js(j)}}{2\,dy}
$$
とする。速度の符号にかかわらず、各方向の両側の隣接点を用いる。滑らかな場に対して、この演算子は空間 2 次精度である。

## 4. 失敗条件と制約
次の場合は不正な入力であり、`guard_pass` は偽となる: `nx<3`、`ny<3`、`dx<=0`、`dy<=0`、または `ie`, `iw` のいずれかの要素が `1..nx` の範囲外であるか `jn`, `js` のいずれかの要素が `1..ny` の範囲外である場合。場の値は検査しない。

## 5. 公開 API と互換性
公開される演算は `centered2__advect` のみである。§5.1 に対するいかなる変更も、新しい `MINOR` バージョンとしてリリースする。すべての空間演算子部品は同一の引数リストを公開し、これにより `profile` は呼び出し側を一切変更せずにそれらを交換できる。

### 5.1 正準インタフェースブロック
```yaml
module_parameters:
- {name: dp, value: float64}
types: []
procedures:
- kind: subroutine
  name: centered2__advect
  args:
  - {name: nx, rank: 0, intent: in, spec: {type: integer}}
  - {name: ny, rank: 0, intent: in, spec: {type: integer}}
  - {name: dx, rank: 0, intent: in, spec: {type: real, kind: dp}}
  - {name: dy, rank: 0, intent: in, spec: {type: real, kind: dp}}
  - {name: ie, rank: 1, intent: in, spec: {type: integer}, dims: [nx]}
  - {name: iw, rank: 1, intent: in, spec: {type: integer}, dims: [nx]}
  - {name: jn, rank: 1, intent: in, spec: {type: integer}, dims: [ny]}
  - {name: js, rank: 1, intent: in, spec: {type: integer}, dims: [ny]}
  - {name: u, rank: 2, intent: in, spec: {type: real, kind: dp}, dims: [nx, ny]}
  - {name: v, rank: 2, intent: in, spec: {type: real, kind: dp}, dims: [nx, ny]}
  - {name: q, rank: 2, intent: in, spec: {type: real, kind: dp}, dims: [nx, ny]}
  - {name: a, rank: 2, intent: out, spec: {type: real, kind: dp}, dims: [nx, ny]}
  - {name: guard_pass, rank: 0, intent: out, spec: {type: logical}}
```

## 6. 禁止事項
速度の符号によって隣接点を選ぶこと、数値拡散を加えること、およびいかなるフラックス形式・保存形式も禁止する。隣接表の代わりにインデックスに対する剰余演算を用いることを禁止する。

## 7. 追跡可能性
選択されたプロファイルがこの部品を用いる場合、実行ファイルはその出力に `space_id=centered2` と `space_version`（この版）を記録する（問題 `pulse` §7）。

## 8. 試験の参照
このディレクトリの `tests.md`、`test_profile_version` `0.2.0`。

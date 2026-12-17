# 管理仕様: 中心差分による相対渦度の診断（部品仕様）

日本語 · [English](controlled_spec.md)

## 0. メタ情報
- `spec_id`: `vorticity`
- `spec_version`: `0.2.0`
- `status`: `controlled_draft`
- `spec_kind`: `component`
- `domain`: `dynamics`
- `family`: `shallow_water`

## 1. 責務と範囲
この `component` は、速度場の相対渦度 `s = ∂v/∂x - ∂u/∂y` を 2 次精度中心差分によって診断する。この部品はすべてのプロファイルで同じように用いられ（プロファイルによって選択されるものではない）、力学へはフィードバックしない。

## 2. 入出力契約
入力: `nx`, `ny`、`dx`, `dy` [m]、隣接表 `ie`, `iw`, `jn`, `js`、`u`, `v` [m/s]（`nx` × `ny`）。出力: `s` [1/s]（`nx` × `ny`）および `guard_pass`。

**公開シグネチャ。** 公開される引数は、正確に次のとおりであり、この順序に従う: `nx`, `ny`, `dx`, `dy`, `ie`, `iw`, `jn`, `js`, `u`, `v`, `s`, `guard_pass`（§5.1）。

## 3. 演算の定義
公開される演算は `vorticity__diagnose` である。すべてのセルにおいて、`D_x`, `D_y` を `primitive_rhs` §3 のとおりとして、
$$
s_{i,j}=\frac{v_{ie(i),j}-v_{iw(i),j}}{2\,dx}-\frac{u_{i,jn(j)}-u_{i,js(j)}}{2\,dy}
$$
とする。

## 4. 失敗条件と制約
次の場合は不正な入力であり、`guard_pass` は偽となる: `nx<3`、`ny<3`、`dx<=0`、`dy<=0`、またはいずれかの隣接表の要素が範囲外である場合。

## 5. 公開 API と互換性
公開される演算は `vorticity__diagnose` のみである。§5.1 に対するいかなる変更も、新しい `MINOR` バージョンとしてリリースする。

### 5.1 正準インタフェースブロック
```yaml
module_parameters:
- {name: dp, value: float64}
types: []
procedures:
- kind: subroutine
  name: vorticity__diagnose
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
  - {name: s, rank: 2, intent: out, spec: {type: real, kind: dp}, dims: [nx, ny]}
  - {name: guard_pass, rank: 0, intent: out, spec: {type: logical}}
```

## 6. 禁止事項
プロファイルがどの空間部品を選択するかにかかわらず、ここで風上差分または片側差分を用いることを禁止し、`f_cor` を加えることを禁止する（これは絶対渦度ではなく相対渦度である）。

## 7. 追跡可能性
実行ファイルは、その出力に `vorticity_id=vorticity` と `vorticity_version`（この版）を記録する（問題 `pulse` §7）。

## 8. 試験の参照
このディレクトリの `tests.md`、`test_profile_version` `0.2.0`。

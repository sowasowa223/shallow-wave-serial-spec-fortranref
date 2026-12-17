# 管理仕様: 二重周期の隣接インデックス（部品仕様）

日本語 · [English](controlled_spec.md)

## 0. メタ情報
- `spec_id`: `periodic`
- `spec_version`: `0.2.0`
- `status`: `controlled_draft`
- `spec_kind`: `component`
- `domain`: `dynamics`
- `family`: `shallow_water`

## 1. 責務と範囲
この `component` は、一様な `nx` × `ny` 格子の二重周期境界を、各列および各行について東・西・北・南の隣接点のインデックスを公開することによって定義する。他のすべての部品は隣接点にこれらの表を通じてのみ到達するため、この部品を置き換えることで境界の扱いを置き換えることができる。この部品はいかなる場も読み書きせず、ハロセルは存在しない（`spec/CONVENTIONS.md` §3）。

## 2. 入出力契約
入力は格子の大きさ `nx` および `ny` である。出力は整数の表 `ie`, `iw`（長さ `nx`）、`jn`, `js`（長さ `ny`）および `guard_pass`（§4）である。

**公開シグネチャ。** 公開される引数は、正確に次のとおりであり、この順序に従う: `nx`, `ny`, `ie`, `iw`, `jn`, `js`, `guard_pass`（§5.1）。

## 3. 演算の定義
公開される演算は `periodic__neighbors` である。`mod(a, b)` を非負の剰余として、
$$
ie(i)=\mathrm{mod}(i, nx)+1,\qquad iw(i)=\mathrm{mod}(i+nx-2, nx)+1,\qquad i=1..nx
$$
$$
jn(j)=\mathrm{mod}(j, ny)+1,\qquad js(j)=\mathrm{mod}(j+ny-2, ny)+1,\qquad j=1..ny
$$
とする。したがって `ie(nx)=1`, `iw(1)=nx`, `jn(ny)=1`, `js(1)=ny` であり、それ以外の要素はすべて隣り合うインデックスである。

## 4. 失敗条件と制約
`nx<3` または `ny<3` は不正な入力であり、`guard_pass` は偽となる。各方向に 3 点という格子は、あるセルの東と西（北と南）の隣接点が互いに異なり、かつそのセル自身とも異なるセルとなる最小の格子である。

## 5. 公開 API と互換性
公開される演算は `periodic__neighbors` のみである。§5.1 に対するいかなる変更も、新しい `MINOR` バージョンとしてリリースする（`spec/CONVENTIONS.md` §5）。

### 5.1 正準インタフェースブロック
```yaml
module_parameters: []
types: []
procedures:
- kind: subroutine
  name: periodic__neighbors
  args:
  - {name: nx, rank: 0, intent: in, spec: {type: integer}}
  - {name: ny, rank: 0, intent: in, spec: {type: integer}}
  - {name: ie, rank: 1, intent: out, spec: {type: integer}, dims: [nx]}
  - {name: iw, rank: 1, intent: out, spec: {type: integer}, dims: [nx]}
  - {name: jn, rank: 1, intent: out, spec: {type: integer}, dims: [ny]}
  - {name: js, rank: 1, intent: out, spec: {type: integer}, dims: [ny]}
  - {name: guard_pass, rank: 0, intent: out, spec: {type: logical}}
```

## 6. 禁止事項
ハロセルまたはゴーストセル、場の複製、および §3 の周期写像以外のいかなる境界も禁止する。他の部品の内部で、これらの表の代わりに独自の剰余演算によって隣接点を求めることを禁止する。

## 7. 追跡可能性
実行ファイルは、その出力に `boundary_id=periodic` と `boundary_version`（この版）を記録する（問題 `pulse` §7）。

## 8. 試験の参照
このディレクトリの `tests.md`、`test_profile_version` `0.2.0`。

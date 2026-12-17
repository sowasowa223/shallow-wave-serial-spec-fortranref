# Controlled Spec: 前進オイラー法による時間更新（部品仕様）

日本語 · [English](controlled_spec.md)

## 0. メタ情報
- `spec_id`: `euler`
- `spec_version`: `0.2.0`
- `status`: `controlled_draft`
- `spec_kind`: `component`
- `domain`: `dynamics`
- `family`: `shallow_water`

## 1. 責務と範囲
この `component` は、旧状態ですでに評価された右辺 `R(Qⁿ)` を受け取り、状態 `Q = (h, u, v)` に対して 1 次の前進オイラー法による状態更新を行う。これは 1 段の時間部品であり、その段の手順（§3）は、呼び出し側が行う 1 回の右辺評価と、それに続く `euler__advance` の 1 回の呼び出しからなる。右辺の評価も境界の適用も行わない。

## 2. 入出力の取り決め
入力：`nx`, `ny`；時間刻み `dt` [s]；旧状態 `h`, `u`, `v`；その右辺 `rh`, `ru`, `rv`。出力：新状態 `h_new`, `u_new`, `v_new` および `guard_pass`。すべての場は `nx` × `ny` である。

**公開シグネチャ。** 公開引数は、この順序で厳密に次のとおりである：`nx`, `ny`, `dt`, `h`, `u`, `v`, `rh`, `ru`, `rv`, `h_new`, `u_new`, `v_new`, `guard_pass`（§5.1）。出力は入力とは別の配列である。

## 3. 演算の定義
`Qⁿ` から `Qⁿ⁺¹` への 1 ステップの段の手順：
1. 呼び出し側が `R⁰ = R(Qⁿ)` を評価する。
2. 呼び出し側が `Qⁿ` と `R⁰` を渡して `euler__advance` を呼び出す。この演算は、各セルで `h`, `u`, `v` のそれぞれについて次を返す。
$$
q^{n+1}=q^{n}+\Delta t\,r^{0}
$$

## 4. 失敗条件と制約
`guard_pass` を偽とする不正な入力：`nx<1`、`ny<1`、`dt<=0`。

## 5. 公開 API と互換性
公開演算は `euler__advance` のみである。§5.1 または段の手順の変更はすべて新しい `MINOR` 版として公開する。

### 5.1 正準インターフェースブロック
```yaml
module_parameters:
- {name: dp, value: float64}
types: []
procedures:
- kind: subroutine
  name: euler__advance
  args:
  - {name: nx, rank: 0, intent: in, spec: {type: integer}}
  - {name: ny, rank: 0, intent: in, spec: {type: integer}}
  - {name: dt, rank: 0, intent: in, spec: {type: real, kind: dp}}
  - {name: h, rank: 2, intent: in, spec: {type: real, kind: dp}, dims: [nx, ny]}
  - {name: u, rank: 2, intent: in, spec: {type: real, kind: dp}, dims: [nx, ny]}
  - {name: v, rank: 2, intent: in, spec: {type: real, kind: dp}, dims: [nx, ny]}
  - {name: rh, rank: 2, intent: in, spec: {type: real, kind: dp}, dims: [nx, ny]}
  - {name: ru, rank: 2, intent: in, spec: {type: real, kind: dp}, dims: [nx, ny]}
  - {name: rv, rank: 2, intent: in, spec: {type: real, kind: dp}, dims: [nx, ny]}
  - {name: h_new, rank: 2, intent: out, spec: {type: real, kind: dp}, dims: [nx, ny]}
  - {name: u_new, rank: 2, intent: out, spec: {type: real, kind: dp}, dims: [nx, ny]}
  - {name: v_new, rank: 2, intent: out, spec: {type: real, kind: dp}, dims: [nx, ny]}
  - {name: guard_pass, rank: 0, intent: out, spec: {type: logical}}
```

## 6. 禁止事項
この部品の内部で右辺・空間演算子・境界を評価することを禁止し、この更新を `primitive_rhs` の内部に組み込むことを禁止する。安定化のための修正（クリッピング、フィルタリング、時間刻み制御）はすべて禁止する。更新は厳密に §3 のとおりとする。

## 7. 追跡可能性
選択されたプロファイルがこの部品を用いる場合、実行プログラムは出力に `time_id=euler` と `time_version`（この版）を記録する（問題 `pulse` §7）。

## 8. 試験の参照
このディレクトリの `tests.md`、`test_profile_version` `0.2.0`。

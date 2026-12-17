# CLAUDE.md

このリポジトリは、逐次2次元浅水波モデルの**仕様駆動開発**用リポジトリです。仕様（`spec/`）が唯一の正本で、実装（`src/`, `tests/`, `Makefile`）は仕様から作ります。

## 守ること

- **`spec/` と `tools/` は、ユーザーに明示的に頼まれたとき以外は編集しない。** 実装中に仕様の不足・矛盾・誤りに気づいたら、推測で補ったり実装側で回避したりせず、作業を止めてユーザーに報告する（どのファイルの何節か、何が決まっていないか、考えられる選択肢）。
- 正本は英語版（`*.md`）。日本語版（`*.ja.md`）は対訳で、食い違えば英語版に従う。
- 最初に `spec/CONVENTIONS.md` を読む。配列の形・添字・公開インターフェースの書き方・版の規則・試験の判定方法はすべてそこにある。
- 各部品の公開手続きは、その `controlled_spec.md` §5.1 の YAML ブロックどおりに作る（名前・引数の順序・型・次元・intent を変えない。手続きを追加で公開しない）。
- 期待値（`tests.md` の生成ブロック、`spec/problem/shallow_water/pulse/golden/`）は仕様の一部。手で書き換えず、実装をそれに合わせる。合わない場合は実装の誤りを疑い、それでも仕様側の誤りと考えるならユーザーに報告する。
- 実行環境は `spec/targets/fortran_cpu_serial.yaml`。MPI・OpenMP・`-ffast-math` などは使わない。
- 既存の浅水波モデルのコードは参照しない（`pulse` §1）。仕様に書いていないことは仕様の欠陥として報告する。

## 配置

| 場所 | 中身 |
|---|---|
| `spec/` | 仕様（部品・プロファイル・問題・実行環境・カタログ） |
| `tools/reference/` | 期待値を作る独立参照実装（Python）と生成スクリプト |
| `tools/reference_fortran/` | pulse の期待値を作る Fortran 参照実装（旧モデルを仕様の設定に合わせたもの） |
| `tools/check_specs.py` | 仕様の整合チェック（CI で実行） |
| `src/` | 実装（部品ごとに `<spec_id>_mod` の1モジュール、pulse の駆動部、主プログラム） |
| `tests/` | 各 `tests.md` を実行する試験コード |

## よく使うコマンド

```bash
python3 -I tools/check_specs.py          # 仕様の整合チェック
make all && make test                    # 実装のビルドと全試験（実装がある場合）
./pulse spec/problem/shallow_water/pulse/pulse.nml   # 基準実験
```

## 仕様を変更するとき（ユーザーに頼まれた場合のみ）

1. 英語版と日本語版の両方を直す。YAML ブロックと生成ブロックは両者で同一にする。
2. 式・インターフェース・試験を変えたら版を上げる（`spec/CONVENTIONS.md` §5）。カタログ、`deps.yaml`、依存側の制約も合わせて直す。
3. 参照実装を仕様に合わせて直し、`python3 -I tools/reference/make_golden.py --write` で期待値を作り直す。pulse の期待値は Fortran 参照実装 `tools/reference_fortran/`、部品の試験の期待値は `tools/reference/swm_reference.py` から作られる。値の出どころを変えたときは `--write --force` を使い、対象外の期待値が丸めの差で書き換わっていないか確認する。
4. `python3 -I tools/check_specs.py` が 0 error になることを確認する。

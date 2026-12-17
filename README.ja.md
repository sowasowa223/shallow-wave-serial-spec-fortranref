# 逐次2次元浅水波モデル仕様

日本語 · [English](README.md)

平坦で二重周期の平面上で水位偏差と水平速度を時間発展させ、各ステップを NetCDF に書き出す、1プロセス・1スレッドの Fortran モデルの仕様です。[spec2science](https://github.com/seiya/spec2science) の流儀に従っています。各部品は言語に依存しない形で公開インターフェースを固定し、各部品と問題には具体的な入力と期待値を持つ `tests.md` があり、実装者（人でも LLM でも）が自分で決める余地を残しません。

まず [spec/CONVENTIONS.ja.md](spec/CONVENTIONS.ja.md) を読んでください（配列の形、インターフェースの書き方、版の規則、試験の判定方法）。英語版が正本で、日本語版はその対訳です。

| 読む順 | 定めていること |
|---|---|
| [pulse](spec/problem/shallow_water/pulse/controlled_spec.ja.md)（[試験](spec/problem/shallow_water/pulse/tests.ja.md)） | 実行プログラム：設定（namelist）、初期条件、ステップの組み立て、NetCDF 出力、エラー |
| [centered2_euler](spec/profile/dynamics/shallow_water/centered2_euler/controlled_spec.ja.md) | プロファイル：実行に使う部品の組み合わせ（唯一のプロファイルで、既定） |
| [primitive_rhs](spec/component/dynamics/shallow_water/primitive_rhs/controlled_spec.ja.md) · [periodic](spec/component/dynamics/shallow_water/periodic/controlled_spec.ja.md) · [centered2](spec/component/dynamics/shallow_water/centered2/controlled_spec.ja.md) · [euler](spec/component/dynamics/shallow_water/euler/controlled_spec.ja.md) · [vorticity](spec/component/dynamics/shallow_water/vorticity/controlled_spec.ja.md) | 部品：それぞれ1つの演算と、その公開インターフェース（§5.1）と `tests.md` |
| [fortran_cpu_serial](spec/targets/fortran_cpu_serial.yaml) | 実行環境：コンパイラ、フラグ、ライブラリ、ファイル配置 |
| [spec_catalog.yaml](spec/registry/spec_catalog.yaml) | 全仕様の版とパス |

## プロファイルの選び方

実行プログラムは namelist `&pulse_config` を読みます（基準設定は [pulse.nml](spec/problem/shallow_water/pulse/pulse.nml)）。`profile_id` と `profile_version` で実行時にプロファイルを選び、未知の ID・版の不一致・未実装のプロファイルは、出力を作る前にエラーで停止します。

## 拡張するには

- **新しい空間差分**：`centered2__advect` と同じ引数の部品を別名で追加し、その `tests.md`、それを選ぶプロファイルを用意して、pulse §4 にプロファイルを加える。
- **新しい時間積分**：部品とその段の手順（`euler` §3 のような）を追加する。段の手順は pulse §7 に列挙するので、問題仕様の版も上がる。
- 式・インターフェース・試験を変えたら版を上げる（`spec/CONVENTIONS.md` §5）。

## 期待値と CI

`tools/reference/swm_reference.py` は仕様を Python/NumPy に書き写した独立参照実装です。`tools/reference_fortran/` は以前の社内 Fortran モデルを `pulse` の設定に合わせたもので、`pulse` の期待値はこちらから、部品の試験の期待値は Python 参照実装から作ります。`tools/reference/make_golden.py` が、各 `tests.md` の期待値と `pulse/golden/` のファイルをすべて生成します。`tools/check_specs.py` は、カタログ・版・依存関係・対訳・リンク・期待値が最新かを確認します。どちらも CI で実行されます。

```bash
pip install -r requirements.txt   # tools/reference_fortran 用に gfortran と netcdf-fortran (nf-config) も必要
python3 -I tools/check_specs.py
```

## 出典

基準設定の数値的な選択（中心差分、前進 Euler、r = 1 で意図的に途切れる `cos²` の山）は、以前の浅水波モデルに由来します。仕様はそれだけで完結しており、そのモデルのコードは必要ありません。

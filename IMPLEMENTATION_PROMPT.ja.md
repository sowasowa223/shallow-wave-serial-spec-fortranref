このリポジトリの spec/ にある仕様書を使って、Fortran で逐次2次元浅水波モデルを
実装し、ビルド・実行・検証してください。CLAUDE.md の指示に従ってください。

【仕様の読み方】
1. spec/CONVENTIONS.md（英語版が正本）を読み、配列・インターフェース・版・試験の規則を把握する。
2. spec/problem/shallow_water/pulse/controlled_spec.md と tests.md を読み、
   実行時設定（namelist）、初期条件、ステップの組み立て、NetCDF 出力、エラー処理を確認する。
3. spec/registry/spec_catalog.yaml から、各プロファイルとその deps.yaml が選ぶ部品の仕様を読む。
4. spec/targets/fortran_cpu_serial.yaml で、コンパイラ・フラグ・ライブラリ・配置を確認する。

【今回実装する範囲】
・部品5つ（periodic, centered2, primitive_rhs, euler, vorticity）を、
  各 §5.1 の公開インターフェースどおりに、部品ごとに1モジュールで実装する。
・pulse 問題を実装し、centered2_euler プロファイル（唯一のプロファイル）で実行できるようにする。
・実装は src/、試験コードは tests/、ビルドは Makefile（all / test / clean）に置く。

【確認】
・各部品の tests.md の全試験を実行する。
・pulse の tests.md の全試験を実行する（tiny → mid → base → 出力形式 → 選択 → エラー）。
  期待値は spec/problem/shallow_water/pulse/golden/ の CSV と比較する。
・最終報告には、ビルドと実行のコマンド、各試験の合否、golden との最大誤差、
  実行できなかった項目とその理由、仕様の不足・矛盾として報告すべき点を記載する。

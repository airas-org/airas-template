# 実行の設定（verification/execution.json）の例

検証機構（airas の `python -m airas.verification observe_experiment`）は、宣言の `declaredCommit` の commit を取り出し、その中の `verification/execution.json` に従って、データを用意し、実験を動かし、観測したものを `run-output/` に残す。

## 例

まず `rust_on_runner.json` から始める。ほかの 3 つは、本番まで動いた Python の研究のものから作った。頭が `//` の行は、コメントとして読み飛ばす。

| ファイル | 使う場面 | 元 |
|---|---|---|
| `rust_on_runner.json` | Rust の実験（既定）。Python にするときの書き方を、コメントで示す | 試運転と検証まで動いた小さな試しから |
| `without_server.json` | 推論サーバーも LLM も使わない実験 | `auto-res2/lean-first-scigym-5` から、`inference_server` と `llm_proxy` を除き、`sanity` を今の形にしたもの |
| `llama_cpp_on_runner.json` | GitHub のランナーで、llama.cpp の配布物と GGUF のモデルを使う | `auto-res2/lean-first-scigym-5` から、試運転の合成の表の書き方（`sanity`）を今の形にしたもの |
| `vllm_container_on_rikyu.json` | RIKYU の GPU で、vLLM の公式のコンテナ（共有の場所の SIF）を apptainer で動かす | `auto-res2/lean-first-esindy-grn-3` から。アカウントのパスを `<アカウント>` に伏せ、`setup_command` をその研究に固有の部分を除いた形にした |

`vllm_container_on_rikyu.json` を使うときは、テンプレートの `.github/scripts/slurm_job.sh` に、次の行も要る（元の研究では、そのジョブのスクリプト `rikyu/run_full.sh` に書いていた）。`apptainer` と、SIF を開く `unsquashfs` を `PATH` に置く行、モデルをネットから取らない `HF_HUB_OFFLINE=1`、vLLM のキャッシュを run の場所に置く `VLLM_CACHE_ROOT`。

## 欄

| 欄 | 中身 |
|---|---|
| `languages` | 自分で書く実験コードの言語の並び。`rust`（既定の例）と `python`。2 つ以上なら、`command` で起動するものを先頭にする。使うライブラリの言語は問わない。書いた言語の関数が 1 つも観測できなければ、実験は失敗で止まる（Rust は実行ファイルの中の関数、Python は 3.12 以上の処理系で動く関数を観測する）。言語が違っても、`code_paths` の下に同じ名前のファイルを置かない（関数を「ファイルの名前.関数の名前」で見分けるため） |
| `setup_command`、`command` | 環境を作るコマンドと、実験のコマンド。Rust では `["cargo", "build", "--release", "--locked"]` と `["target/release/experiment"]`。Python では、`command` の最初の語が、実験の Python（呼び出しの観測のため 3.12 以上） |
| `code_paths` | 実験コードの置き場。OS の観測は、ここの関数を、読み書きした関数として記録する |
| `parallelism` | 実験の並列数（`threadCount`、`processCount`、`gpuCount`）。スレッドの数の環境変数と `CUDA_VISIBLE_DEVICES` で渡す |
| `datasets` | データ（下の表）。無ければ `[]` |
| `inference_server` | 自前の推論サーバー（下の表）。無ければ書かない（起動しない） |
| `llm_proxy` | LLM の API との通信の中継（下の表）。無ければ書かない |
| `outputs` | artifact に入れる、実験の出力（ファイルかフォルダ）。書き込みも見る |
| `watch_writes`、`watch_reads` | 書き込みと、読むために開くことを、OS の観測で見るファイルかフォルダ |
| `literature` | 実験の前に取得する文献（識別子と版 `source`、取得元 `url`）。リポジトリなら、`source` は `github:<所有者>/<リポジトリ>@<commit>`、`url` は `https://codeload.github.com/<所有者>/<リポジトリ>/tar.gz/<commit>` |

実験には、mode（`full` か `sanity`）が環境変数 `RUN_MODE` で渡る。試運転（`sanity`）では、本番のデータの代わりに合成のデータを置く。

### datasets

`kind` が `parquet` なら表、無ければ npz。

| 欄 | 中身 |
|---|---|
| `name`、`location`、`path` | 名前、取得元（URL かパス）、置く場所 |
| `instance_column`（表） | 行の名前の列 |
| `files`（表） | 行ごとに書き分ける列。`column`、`name`（ファイルの名前）、`places`（その下の `<行の名前>/<name>` に書く場所）、`test`（正解の列なら true。実験の入力とは別の場所に書く） |
| `sanity`（表） | 試運転の合成の表。`file` に、研究リポジトリに commit した parquet の場所を書く。列は本番の表と同じにする。本番のデータからは作らない |
| `sanity`（npz） | 試運転の乱数の配列。`key` と `shape` の並び |
| `test_arrays`（npz） | テストデータの配列の名前 |

### inference_server

| 欄 | 中身 |
|---|---|
| `kind` | 応答とログの読み方。`vllm` なら vLLM の形、無ければ llama.cpp の形 |
| `archive` | サーバーの配布物。`location`（URL かパス）、`path`（置く場所）、`extract_to`（展開する場所）。`path` を書かなければ、写さずに、その場でチェックサムを計算する |
| `source` | `archive` の代わりに、ソースから組むとき（下の例） |
| `model` | モデルのファイルかフォルダ。`location`、`path`（書かなければ、写さずにチェックサムを計算する） |
| `chat_template_file` | chat template のファイル（問い合わせで chat template を答えないサーバーのとき） |
| `command` | サーバーの実行コマンドと引数 |
| `parallelism` | サーバーの並列数。実験の `parallelism` とは別に書く |
| `ready_url` | 応答するまで待つ URL（200 が返れば起動している） |
| `queries` | 起動した後に問い合わせる URL（名前 → URL） |
| `loaded_model_keys` | 問い合わせの結果のうち、読み込んだモデルのパスがある場所（`queries` の名前から始まるキーの並び） |
| `log_pattern` | サーバーの出力のうち、artifact に残す行の形（正規表現） |
| `processed_pattern` | 残した行のうち、処理したリクエストの数として数える行の形（無ければ `log_pattern`） |
| `template_variables` | chat template を当てるときに渡す値（`bos_token` など） |

ソースから組むときの例（RIKYU の GB200 で、llama.cpp を CUDA で組む）。`modules` は、組むときと動かすときに要る環境モジュールで、`.github/scripts/load_modules.sh` が、run の前に読み込む。`command` の最初は `server/build/bin/llama-server` になる。

```json
"source": {"repository": "https://github.com/ggml-org/llama.cpp", "tag": "b12977", "commit": "1579b02545274244eb159d204218d8dfab37baf0",
           "path": "server/llama.cpp", "modules": ["cuda/12.9.2"],
           "configure": ["cmake", "-S", "server/llama.cpp", "-B", "server/build", "-DGGML_CUDA=ON", "-DCMAKE_CUDA_ARCHITECTURES=100",
                         "-DLLAMA_CURL=OFF", "-DCMAKE_BUILD_TYPE=Release"],
           "build": ["cmake", "--build", "server/build", "-j", "32", "--target", "llama-server"],
           "version_command": ["server/build/bin/llama-server", "--version"]}
```

### llm_proxy

実験のプロセスの外で、LLM の API との通信を中継し、やりとりを記録する。実験のプロセスには鍵を渡さない。

| 欄 | 中身 |
|---|---|
| `upstream` | 上流の URL。自前の推論サーバーなら、そのサーバーの URL |
| `key_variable` | 鍵の環境変数の名前。鍵の要らない自前の推論サーバーのときは書かない |
| `base_url_variable` | 実験に中継の場所を渡す環境変数の名前 |
| `port` | 中継の番号 |

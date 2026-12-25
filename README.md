# airas-template（develop ブランチ）

形式化ファーストの研究の、実験リポジトリのテンプレート。検証機構は [airas](https://github.com/airas-org/airas) の `backend/src/airas/verification/` にあり、ここでは、commit を指定して使う。

## 入っているもの

| 置き場 | 中身 |
|---|---|
| `.github/workflows/run_experiment.yml` | 実行用の workflow（入口）。変数 `EXPERIMENT_MACHINE` の計算機の workflow を呼び、宣言（`Declarations.lean` の `declaredCommit`）が指定する commit を取り出して実験を実行し、観測したものを、artifact（`run-output`）に入れる。計算機を増やすときは `experiment_on_<名前>.yml` を足す |
| `.github/workflows/build_declarations.yml` | 宣言のビルド用の workflow。宣言かターゲット主張を push すると自動で動く。Lean をビルドし、記録なしで、メインの主張（T0）の木を定理にして、結果（記録に依る節は未検証）を、artifact（`judgement`）に入れる |
| `.github/workflows/prove.yml`、`.github/scripts/install_aeneas.sh` | 証明用の workflow。Rust の実験コードか、証明を push すると自動で動く。Rust をビルドし、Aeneas で Lean に変換して（artifact `generated`）、仕様どおりであることの証明をビルドする |
| `.github/workflows/verify.yml` | 検証用の workflow。実験の run が成功すると自動で動く。実験の run の artifact と各検証器から記録を組んで `verification/values.json` に書き、Lean で、メインの主張（T0）の木を判定し、結果を、artifact（`judgement`）に入れる |
| `.github/workflows/build_paper.yml` | 論文のビルド用の workflow。論文の埋め込みの定義を、`verification/values.json` と `verification/declared.json` と `verification/judgement.json` から作り、PDF と、開発用の版（文の終わりに番号を付けたもの）をビルドして、artifact（`paper`）に入れる |
| `.github/workflows/verify_paper.yml` | 論文の検証用の workflow。論文のビルドが成功すると自動で動く。Lean で、論文の主張（`PaperClaims.lean` の TP）を判定し、結果を、artifact（`paper-judgement`）に入れる |
| `.github/workflows/experiment_on_runner.yml` | 実験を、GitHub Actions のランナー（GitHub のもの、セルフホスト）で直接動かす |
| `.github/workflows/experiment_on_rikyu.yml`、`.github/scripts/slurm_job.sh` | 実験を、RIKYU の計算ノード（Slurm）で動かす |
| `.github/scripts/load_modules.sh` | 推論サーバーの宣言の環境モジュールを読み込む（RIKYU のジョブと、セルフホストランナーでの実験） |
| `.github/workflows/save_artifacts.yml` | 各 workflow の artifact を、終わったらすぐ、ブランチ `artifacts` に写す |
| `AGENTS.md` | 研究を進める agent が、最初に読むもの（進め方と、守ること）。`CLAUDE.md` は、これを読むよう指すだけ |
| `.claude/settings.json` | agent の hook の設定。道具を使う前と、応答を終えるときに、ログの増えた分（生ログ）と、ハッシュチェーンの値を、このリポジトリのブランチ `agent-log` に足す |
| `.claude/settings.json`、`.codex/hooks.json`、`.gemini/settings.json` | 未検証の節の案内の hook（Claude Code、Codex、Gemini CLI）。応答を終えるときに、最新の検証の run の artifact を GitHub から読み、未検証の節があれば、節と理由を agent に返して続けさせる。Codex と Gemini CLI では、利用者が `/hooks` で hook を許可する |
| `verification/airas_version.txt` | 検証機構（airas）の commit。workflow と hook は、ここから読む |
| `verification/lean/` | Lean のプロジェクトの設定（Lean の版、Aeneas と Mathlib の版、ライブラリ） |
| `paper/templates/` | 論文の様式。`jsai`（人工知能学会。題は日本語だけで、著者、所属、連絡先は書かない。要旨は日本語で書く）、`agents4science_2025`、`iclr2024`、`mdpi`。論文のビルドの workflow が組めるのは、今は `jsai` だけ（platex） |
| `Cargo.toml`、`Cargo.lock`、`rust-toolchain.toml` | Rust のクレートの設定（名前は `experiment` のまま使う）と、Rust の版 |
| `src/` | 実験コードの置き場（言語は問わない） |
| `examples/execution/` | 実行の設定（`verification/execution.json`）の例と、欄の説明 |
| `Dockerfile` | 実験の環境のひな形（まだ workflow からは使わない） |

検証機構の commit は、`verification/airas_version.txt` の 1 行にだけ書いてある。上げるときは、この 1 行を変える。

## 研究ごとに足すもの

| もの | 置き場 |
|---|---|
| 仕様の正本 | `verification/lean/Specifications/`（宣言が import する） |
| 宣言 | `verification/lean/Declarations.lean` |
| ターゲット主張 | `verification/lean/TargetClaims.lean` |
| 論文の主張 | `verification/lean/PaperClaims.lean` |
| 実行の設定 | `verification/execution.json` |
| 実験コードと、その依存 | `src/`、`pyproject.toml`、`uv.lock`（Rust なら `Cargo.toml`、`Cargo.lock`） |
| Rust から変換した Lean（`prove` の artifact `generated` をそのまま置く） | `verification/lean/Generated/` |
| Rust が仕様どおりであることの証明 | `verification/lean/Proofs/` |
| 論文の中身 | `paper/main.tex`（`paper/templates/` の様式を 1 つ、`paper/` に写して書く） |
| 実験を動かす計算機 | リポジトリの変数 `EXPERIMENT_MACHINE`（`runner` か `rikyu`。無ければ `runner`） |
| 実験を動かすランナー（`runner` のとき） | リポジトリの変数 `EXPERIMENT_RUNNER`（無ければ `ubuntu-latest`） |
| 検証、論文、保存を動かすランナー | リポジトリの変数 `RUNNER`（無ければ `ubuntu-latest`）。研究者が手を入れられる計算機にはしない |
| RIKYU に SSH で入るランナー（`rikyu` のとき） | リポジトリの変数 `RIKYU_RUNNER`（無ければ `RUNNER`） |
| LLM as a judge のモデル | リポジトリの変数 `LLM_JUDGE_MODEL`（無ければ `rikyu/kimi-k3.1-pro`）。書き方は airas の LiteLLMClient に従う |
| LLM の鍵（LLM as a judge を使うとき、実験で LLM を呼ぶとき） | リポジトリの secret（`RIKYU_API_KEY` か `VERCEL_AI_GATEWAY_API_KEY`。実験で呼ぶ鍵は、中継だけが使う） |

## 始め方

agent の最初の道具の呼び出しから、hook が動くようにする。そのために、リポジトリを作って clone するまでは、agent の会話の外で行う。agent のログは、会話の全部が、リポジトリのブランチ `agent-log` に入る。

1. このテンプレートから、リポジトリを作り、clone する。
2. clone したフォルダで、agent を起動する（hook の設定は、そのフォルダの `.claude/settings.json` から読まれる）。
3. agent が、宣言、実験コードを書き、試運転（sanity）、本番（full）、検証、論文のビルド、論文の検証の順に、workflow を起動する。

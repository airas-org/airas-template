# formal-first-experiment-template

形式化ファーストの研究の、実験リポジトリのテンプレート。検証機構は [formal-first-verification](https://github.com/auto-res2/formal-first-verification) にあり、ここでは、commit を指定して使う。

## 入っているもの

| 置き場 | 中身 |
|---|---|
| `.github/workflows/run_experiment.yml` | 実行用の workflow。宣言が指定する commit を取り出して実験を実行し、観測したものを、artifact（`run-output`）に入れる |
| `.github/workflows/verify_claims.yml` | 検証用の workflow。検証器から値を取り、Lean で、メインの主張（C01）と、その下の主張を判定し、結果を、artifact（`verified-values`）に入れる |
| `.github/workflows/build_paper.yml` | 論文のビルド用の workflow。論文の埋め込みの定義を、`formal/claims.json` から作り、PDF をビルドして、artifact（`paper`）に入れる。開発用の版（文の終わりに番号を付け、埋め込みの無い文を赤にしたもの）もビルドして、artifact（`paper-review-view`）に入れる |
| `.github/workflows/verify_paper.yml` | 論文の検証用の workflow。Lean で、論文の主張（P01）と、その下の主張を判定し、結果を、artifact（`verified-paper`）に入れる |
| `AGENTS.md` | 研究を進める agent が、最初に読むもの（進め方と、守ること）。`CLAUDE.md` は、これを読むよう指すだけ |
| `.claude/settings.json` | agent の hook の設定。道具を使う前と、応答を終えるときに、ログの増えた分（生ログ）と、ハッシュチェーンの値を、このリポジトリのブランチ `agent-log` に足す |
| `formal/verification_mechanism.txt` | 検証機構の commit。workflow と hook は、ここから読む |
| `formal/lean/` | Lean のプロジェクトの設定（Lean の版、Mathlib の版） |
| `paper/` | 論文の骨組み（`main.tex`）と、人工知能学会の様式（`jsaiac.sty`）。題は日本語だけで、著者、所属、連絡先は書かない。要旨は日本語で書く |

検証機構の commit は、`formal/verification_mechanism.txt` の 1 行にだけ書いてある。上げるときは、この 1 行を変える。

## 研究ごとに足すもの

| もの | 置き場 |
|---|---|
| 宣言 | `formal/claims.json` |
| 実行の設定 | `formal/execution.json` |
| 実験コードと、その依存 | `src/`、`pyproject.toml`、`uv.lock` |
| 論文の中身 | `paper/main.tex` |
| LLM の鍵（LLM as a judge を使うとき、実験で LLM を呼ぶとき） | リポジトリの secret（`RIKYU_API_KEY` か `VERCEL_AI_GATEWAY_API_KEY`。実験で呼ぶ鍵は、中継だけが使う） |

## 始め方

agent の最初の道具の呼び出しから、hook が動くようにする。そのために、リポジトリを作って clone するまでは、agent の会話の外で行う。agent のログは、会話の全部が、リポジトリのブランチ `agent-log` に入る。

1. このテンプレートから、リポジトリを作り、clone する。
2. clone したフォルダで、agent を起動する（hook の設定は、そのフォルダの `.claude/settings.json` から読まれる）。
3. agent が、宣言、実験コードを書き、試運転（sanity）、本番（full）、検証、論文のビルド、論文の検証の順に、workflow を起動する。

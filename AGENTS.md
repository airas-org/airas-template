# AGENTS.md

形式化ファーストの研究の、実験リポジトリ。研究を進める agent は、最初にこのファイルを読む。仕組みの説明は、検証機構の docs（https://github.com/auto-res2/lean-first-verification/tree/main/docs）にある。

## 進め方

1. 仕様の正本（`verification/lean/Specifications/`）と、実験コード（`src/`）と、実行の設定（`verification/execution.json`）を書いて、commit する。実行の設定の例と欄の説明は `examples/execution/`。
2. 宣言（`verification/lean/Declarations.lean`）と、ターゲット主張（`verification/lean/TargetClaims.lean`）を書いて、commit する。辞書と仕様のテンプレートは、`uv run --quiet --no-project --python 3.12 --with-requirements verification/airas_version.txt python -m airas.verification copy_lean_files` で `verification/lean` に写す（commit しない）。 push すると、`build_declarations` が自動で動く。Lean がビルドでき、記録に依る節が未検証の木が書けることを確かめる。失敗したら、直して push する。
3. 実験コードが仕様どおりであることを証明する。push すると、`convert_and_prove` が自動で動く。artifact `generated`（`Cargo.lock` と、Rust から変換した Lean）をそのまま commit し、それについての証明を `verification/lean/Proofs/` に書いて push する。失敗したら、ログの理由を読んで、Rust か証明を直し、通るまで繰り返す。仕様は変えない。通ったら、その commit の番号を、宣言の `declaredCommit` に入れて commit する。後で実験コードを変えたら、もう一度証明を通して、`declaredCommit` も変える。
4. 試運転をする。`run_experiment sanity` を起動する（成功すると `verify_experiment` が自動で動く）。`build_paper` を起動する（成功すると `verify_paper` が自動で動く）。通るまで、何度やり直してもよい。
5. 本番を実行する。`run_experiment full`。
6. 本番の run が成功すると、`verify_experiment` が自動で動く。出力（artifact `judgement`。`verification/declared.json` を含む）を、そのまま commit する。未検証の節があれば、利用者に示す。その節を分解し、式を利用者に示して、試運転と本番をもう一度実行する。
7. 論文（`paper/main.tex`）と、論文の主張（`verification/lean/PaperClaims.lean`）を書いて commit し、`build_paper` を起動する（成功すると `verify_paper` が自動で動く）。出力（artifact `paper-judgement`）を、そのまま commit する。論文の照合は、ビルドの commit から見て `verification/judgement.json` を最後に変えた commit の判定を使う。

## 守ること

- 本番は、もう一度実行してよい。本番の run は、失敗したものや止まったものも含めて、すべて履歴に残す。消さない。
- 検証（`verify_experiment`、`verify_paper`）は、自動で動く。自分で起動したり、やり直したりしない。
- 宣言（`Declarations.lean` と `TargetClaims.lean`）、workflow、hook の設定、検証機構の版（`verification/airas_version.txt`）を変えるのは、本番を起動する前だけ。本番の後に変えたら、本番をもう一度実行する。
- 評価に使うデータの中身を見ない。試しは、試運転の合成データで行う。
- 実験、検証、論文のビルドは、workflow で動かす。手元で動かした結果は、証拠にしない。
- 本番の `run-output` は、手元に取り込まない。取り込むのは、検証の出力と、論文の artifact だけ。
- 鍵の中身を読まない、表示しない。鍵は、リポジトリの secret に置く。
- 偽の行、値が取れない行、未検証の節は、そのまま報告する。偽を真にするために、宣言や条件を後から変えない。未検証の節は、分解して、本番をもう一度実行してよい。
- Lean の命題を足すとき、変えるときは、式を利用者に見せる。

## 宣言の書き方

- 工程の定義（`C_…`）に、この研究の値を入れた命題は、名前を `c1`、`c2`、… にする（例: `def c1 (record : Record) : Prop := C_UsesEnvironment record env`）。
- `C_…`、`B_…`、`A_…` の 1 つで書ける主張は、T にしない（例: 「x と y は一致する」は `B_Matches x y` で言えるので、`def T5 … := B_Matches x y` とは書かず、それを使う T の式にじかに書く）。
- c と T の説明（コメント）には、Lean の式が言うことだけを書く。出どころ、解釈、言い換えを足さない。
- 新しい条件の文は、既にある条件の文の型に揃える。
- 仕様の `origin` には、別のリポジトリから取った仕様なら、その場所（`github:<所有者>/<リポジトリ>@<commit>/<パス>#L<始めの行>-L<終わりの行>`）を書き、同じ場所を文献の記載（`C_RefersToEntry`、`C_UsesEntry`）として宣言する。自分で書いた仕様なら `""`。
- 検証できない条件と、まだ証明していない T は、命題を書いたうえで、証明を `sorry` で置く（例: `theorem T4.proof (record : Record) : T4 record := sorry`）。検証は、その節と、その上の節を、未検証にする。真にしない。
- 節の命題や、その定理が、`sorry` か、axiom（Lean の標準のもの、公理 A1〜A3 の文、公理として置いた信頼性条件の文のほか）に頼ると、その節は未検証になる。
- `execution.json` の `languages` に 2 つ以上の言語を書いたときは、`DeclaredCode` の `languages` に、処理系の名前と版を同じ順に並べる。先頭でない言語の依存ライブラリは、名前の前に言語を付ける（例: `("python:numpy", "2.5.5")`）。
- 自分で書くコードに Python が無い実験で、Python を埋め込むか起動するときは、`DeclaredCode` の `dependencies` に、Python の版（`("python", "CPython 3.12.16")`）と、読み込んだ置き場にある Python のパッケージ（`("python:numpy", "2.5.5")`）も書く。値と並びは、試運転の記録（`code.json`）のとおりに書く。実験が読み込んだ共有ライブラリが、依存にも、言語の処理系にも、OS のパッケージにも入っていないと、`C_UsesCode` は偽になる。
- 計算機は、`DeclaredHardwareAndOs` の `machine` に、自前の計算機（`.own`）か、外部サービスの計算機（`.service`）のどちらかで書く。外部サービスの計算機は、`MachineTypes` にある名前で指す（例: `machine := .service MachineTypes.ubicloudStandard8`）。自前の計算機は、CPU（`recordedCpus`）とカーネルのリリース（`recordedKernelReleases`）に、試運転の記録の値を並べる。外部サービスの計算機は、記録に出た CPU とカーネルのリリースが AIRAS のリストに無いと、照合が偽になる（リストは AIRAS の側で足す）。
- LLM の送り先は、`DeclaredLlmCall` の `endpoint` に、自前ホスト（`.selfHosted "<送り先>"`）か、外部サービス（`.service "<送り先>"`）のどちらかで書く。
- 外部サービスを宣言すると、「実験に使われた計算機の値は、計算機が返した値と一致する」と「応答したモデルの名前は、レスポンスが返したモデルの名前と一致する」の条件は、その外部サービスが AIRAS のリスト（`MachineTypes.suppliedByService`、`LlmServices.endpoints`）にあれば、公理として置かれる。リストに無い外部サービスと、自前の計算機では、その条件は未検証になる。リストは AIRAS の側にあり、研究のリポジトリでは足せない。

## 実験コードの書き方

- Rust で書く。外部のクレートは、よく知られたものだけを使う。検証器に合わせた独自の作り（独自のエラーの型など）を入れない。
- 仕様の正本（Lean）を先に書く。正本には、研究で行う手順だけを書き、Rust、証明、どの関数の中身が Lean から見えないかは、書かず、考えない。正本と定理の式は変えない。Rust が正本と違って証明が通らないときは、Rust を直す。
- 関数は、部品、ラッパー、つなぎに分け、どれも `src/lib.rs` からたどれるファイルに書く。
  - 部品は、外部の関数を呼ばない計算。定理は、部品の形で書く: `Specifications.ImplementationContract <仕様> <Rust から変換した関数> <入力の対応> <一致の意味>`（どの引数でも、値が返ったなら、その値は仕様の値と一致する）。一致の意味は、`Specifications.Exactly <出力の対応>` か、小数の値の `Specifications.Within <桁数> <出力の対応>`。
  - ラッパーは、外部の関数を包む、`trait` の実装のメソッド（メソッドは `&mut self` を受け取る）。受け取った引数を、そのままの順で、1 つの外部の関数に渡し、その戻り値をそのまま返すだけにする。自作の関数は呼ばない（呼ぶと、未検証になる）。Lean に変換できたメソッドには、境目の形の定理を書く: `Specifications.InterfaceContract <Rust から変換したメソッド> <Rust から変換した外部の関数>`（どちらも名前をそのまま書く。証明は `fun _ _ => rfl` で、`_` は `self` と引数の数だけ並べる）。`src/ask.rs` のメソッド `send` の定理は、`Proofs.ask.send_interface`。定理の無いメソッドは、機械的な検査と LLM as a judge が確かめ、木に「証明せずに受け入れた」と出る。
  - つなぎは、部品とラッパーを、順に呼ぶ関数。部品はじかに呼び、外部の関数だけを、`trait` を通して呼ぶ。定理は、つなぎの形で書く: `Specifications.PipelineContract <Rust から変換した関数> <正本> <一致の意味>`（どの引数でも、呼んだ関数が何を返しても、値が返ったなら、呼んだ関数の順番と渡した値は、正本と同じで、返した値は、正本が同じ応答から作る値と一致する）。中身の見えない関数の代わりに、`Specifications.callOpaqueFunction`（呼んだ関数と渡した値を履歴に足す）を、証明のファイルで、`trait` の実装と、正本に出てくる操作の、両方に当てる。つなぎは、別のつなぎを呼んでよい。証明では、部品の定理と、呼んだつなぎの定理を、Rust が呼ぶ順に使う。
- 工程をつなぐ部分も、つなぎの 1 つの関数（例: `src/pipeline.rs` の `run`）に書き、実装として宣言し、証明する。`T0` には、その関数の `C_ConnectsSteps` を必ず入れる。`src/main.rs` は、その関数を呼び、返した値を書くだけにする。
- 定理が頼ってよい外部のクレートは、実装の宣言の `crates` に、最小限に書く（`Cargo.toml` に書いた名前。Rust の標準ライブラリは書かない）。書いていないクレートを使うと、偽になる（受け入れた関数の中で呼ぶものも数える）。
- Aeneas が変換できない関数は、`convert_and_prove` の run の「Rust を Lean に変換する」のログに、判定が出る。「分けてください」と「書き方が原因」は、Rust を直す。変換できない外部の関数（例: PyO3 の `set_item`）は、`trait` の実装のメソッドに切り出す。受け取った値を違う順で渡すメソッドや、関数を 2 つ以上呼ぶメソッドがあると、偽になる。
- 小数の値（評価指標、集計値など）は、整数（値 × 10^桁数）で返し、結果のファイルにも整数のまま書く。桁数は、宣言の仕様の構成に書く。
- `src/ste.rs` の関数 `smape` の証明は、`verification/lean/Proofs/ste.lean` の定理 `Proofs.ste.smape_eq_spec` に書く。
- 証明は、`propext`、`Classical.choice`、`Quot.sound`、外部の関数と型、受け入れた関数のほかの公理と、`sorry` に頼らない。頼った実装、変換できない実装、証明の無い実装、部品の形でもつなぎの形でもない定理は、未検証になる。

## 論文の書き方

- `paper/templates/jsai/` の `main.tex` と `jsaiac.sty` を `paper/` に写し、その骨組みから書く。題は日本語だけ。著者、所属、連絡先は書かない。要旨は日本語で書く。
- 文は `\target{節}{文}` で、ターゲット主張の木の節を 1 つ指す。偽の節は `\negtarget{節}{文}` で、「“偽の文” は偽である」のような否定の形で書く。
- 値は、じかに書かず、埋め込みで書く。本文に、数字をじかに書かない。
  - 何を使ったか（モデル、設定値、件数など）は、宣言の値（`\decl{鍵}`。鍵は `verification/declared.json` の欄）で書く。予定と違えば c が偽になり、否定の文に宣言の値が残る。
  - 宣言の値は、その宣言を使う c（か、その c を下に持つ T）を指す文にだけ書く。
  - 宣言に値の無い結果（評価指標の集計値など）は、記録の値（`\val{鍵}`。鍵は `verification/values.json` の欄）で書く。整数（値 × 10^桁数）で持つ値は、`\val[<桁数の宣言の名前>]{鍵}` で、小数にして書く。
  - 記録の値（`\val`）を書く文は、run `\val{run.id}` で観測された値として書く。
- 検証の結果（主張の番号、判定、その件数）は、論文に書かない。検証の結果は、文ごとに持つ情報で、本文に書くものではない。
- 書けるのは、検証済みのことだけ。書きたいことが増えたら、先にターゲット主張に足して、検証する。
- 要旨の中で `\ref` を使わない（「??」になる）。
- 文は「。」で終える。開発用の版（artifact `paper` の `review.pdf`）が、文ごとに番号を付け、指す節が未検証のときと、木に無いときだけ赤にする。

## agent のログ

- hook は、最初の道具の呼び出しから動く。hook が失敗しても、道具の呼び出しは止まらない。始めに道具を 1 回呼んだ後、`$HOME/.cache/formal-first-verification/hook-errors.log` に、新しい行が増えていないことを確かめる。増えていれば、止めて報告する。

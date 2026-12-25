#!/bin/bash
# Rust を Lean に変換する道具（Charon と Aeneas）と、Aeneas の Lean のライブラリのビルド済みのファイルを入れる。lake exe cache get の後に、リポジトリの根から動かす。
# 版は verification/lean/lakefile.toml の rev が決める。rustup は、runner に入っているものを使う
set -euo pipefail
version=$(sed -n 's/^rev = "\(nightly-.*\)"$/\1/p' verification/lean/lakefile.toml)
checksum=f23699501b10209661fd5f21882d1d51f474cb82cee581a7829e5e7ebeff2607

archive=$RUNNER_TEMP/aeneas-linux-x86_64.tar.gz
curl -sSfL "https://github.com/AeneasVerif/aeneas/releases/download/$version/aeneas-linux-x86_64.tar.gz" -o "$archive"
echo "$checksum  $archive" | sha256sum --check
mkdir "$RUNNER_TEMP/aeneas"
tar -xzf "$archive" -C "$RUNNER_TEMP/aeneas"
rm "$archive"
echo "$RUNNER_TEMP/aeneas" >> "$GITHUB_PATH"

# lake は、Aeneas を commit で取ってくるので、ビルド済みのファイルを探すためのタグが無い
cd verification/lean
git -C .lake/packages/aeneas fetch --quiet --depth 1 origin "refs/tags/$version:refs/tags/$version"
# 配られているファイルは、環境変数 CI の無い設定で作られている。Aeneas の設定は CI の有無で変わるので、CI 無しで読み直す（-R）。違うと、すべてビルドし直しになる
env -u CI lake -R build @aeneas:release

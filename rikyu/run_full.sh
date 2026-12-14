#!/bin/bash
# 計算ノードで動かす。送られたリポジトリの束（repo.bundle）から、起動された commit を取り出し、検証機構の run を動かす。
# 別の計算機での実行の値（作業の場所の最初のファイル、宣言した commit の中身、記録のチェックサム）を remote.json に書く。
# 引数: 作業の場所（runner が、この run のために $HOME の下に新しく作ったもの）、commit、mode
set -euo pipefail
dir=$1 commit=$2 mode=$3
echo "slurm_job_id=${SLURM_JOB_ID:-none} node=$(hostname) cpus=$(nproc) dir=$dir"
# 作業の場所の最初のファイル（runner が送ったものだけのはず）。何かを書く前に、計算する
initial=$(find "$dir" -type f -exec sha256sum {} + | cut -d' ' -f1 | sort)
nvidia-smi -L || true
source /etc/profile >/dev/null 2>&1 || true
git clone --quiet "$dir/repo.bundle" "$dir/repo"
cd "$dir/repo"
git -c advice.detachedHead=false checkout --quiet --detach "$commit"
test "$(git rev-parse HEAD)" = "$commit"
# 宣言した環境モジュール（推論サーバーを組むときと動かすときに要るもの）を読み込む
modules=$(python3 -c 'import json; print(" ".join(json.load(open("formal/execution.json")).get("inference_server", {}).get("source", {}).get("modules", [])))')
if [ -n "$modules" ]; then module load $modules; fi
# uv と Python とキャッシュは、この run の場所に置く（$HOME の設定には書かない。終わったら、場所ごと消える）
export UV_CACHE_DIR=$dir/uv/cache UV_PYTHON_INSTALL_DIR=$dir/uv/python
curl -LsSf https://astral.sh/uv/0.7.2/install.sh | UV_UNMANAGED_INSTALL=$dir/uv/bin sh >/dev/null
mechanism=("$dir/uv/bin/uv" run --no-project --python 3.13 --with-requirements formal/verification_mechanism.txt)
# 束に入っていた、宣言した commit の中身（tree）。検証器は、同じものを GitHub の側で計算して比べる
declared=$("${mechanism[@]}" python -c 'from lean_first_verification.schema import declarations; print(declarations.declared_commit())')
tree=$(git rev-parse --verify --quiet "$declared^{tree}" || true)
"${mechanism[@]}" python -m lean_first_verification run "$mode"
# 記録を固めて、計算機の側でチェックサムを計算する。runner は、持ち帰ったものと比べる
tar -czf "$dir/run-output.tar.gz" run-output
python3 - "$dir/remote.json" "$tree" "$initial" "$(sha256sum "$dir/run-output.tar.gz" | cut -d' ' -f1)" <<'PY'
import json, sys
path, tree, initial, checksum = sys.argv[1:]
json.dump({"sentCodeChecksum": tree, "initialWorkspaceFiles": initial.split(), "remoteChecksum": checksum}, open(path, "w"))
PY
echo "run_exit=0"

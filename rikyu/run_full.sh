#!/bin/bash
# 計算ノードで動かす。送られたリポジトリの束（repo.bundle）から、起動された commit を取り出し、検証機構の run を動かす。
# 引数: 作業の場所（runner が、この run のために $HOME の下に新しく作ったもの）、commit、mode
set -euo pipefail
dir=$1 commit=$2 mode=$3
echo "slurm_job_id=${SLURM_JOB_ID:-none} node=$(hostname) cpus=$(nproc) dir=$dir"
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
"$dir/uv/bin/uv" run --no-project --python 3.13 --with-requirements formal/verification_mechanism.txt \
  python -m formal_first_verification run "$mode"
echo "run_exit=0"

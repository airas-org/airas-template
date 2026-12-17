# 推論サーバーの宣言（verification/execution.json の inference_server.source.modules）の環境モジュールを読み込む。宣言が無ければ何もしない。
# module は今のシェルの環境を変えるので、実行せずに source で読む。リポジトリの根から読む
modules=$(python3 -c 'import json; print(" ".join(json.load(open("verification/execution.json")).get("inference_server", {}).get("source", {}).get("modules", [])))')
if [ -n "$modules" ]; then
  source /etc/profile >/dev/null 2>&1 || true
  module load $modules
fi

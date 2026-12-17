# 実験の環境のひな形。まだ workflow からは使わない
# 基のイメージは、版と digest で固定する（タグは動くので）
FROM python:3.12.16-slim-trixie@sha256:5b5fe805d367f8f5a359ded6ab2652b7f9a206453ee6ee789c0045ba6ec15016

# uv も、版と digest で固定する。上げるときは 2 つを一緒に変える
COPY --from=ghcr.io/astral-sh/uv:0.12.6@sha256:88bc6eb1ccd4b82efd0e1b530caffabddf50dc2bf612e66c14ea25b8ee8a4d3d /uv /usr/local/bin/uv

WORKDIR /workspace

# uv.lock が無いか、pyproject.toml と合わなければ、ここで止まる（依存を解き直さない）
COPY pyproject.toml uv.lock ./
RUN uv sync --locked --no-cache

COPY . .

CMD ["bash"]

#!/usr/bin/env bash
# 构建并发布 gh-pages：站点文件拷到临时 worktree，绝对路径改相对，提交并推送
# 用法：./scripts/build-gh-pages.sh
set -euo pipefail

ROOT="$(git rev-parse --show-toplevel)"
cd "$ROOT"

STAGE="$(mktemp -d)"
trap 'git worktree remove --force "$STAGE" 2>/dev/null || rm -rf "$STAGE"' EXIT

git worktree add -q "$STAGE" gh-pages

# 只发布站点运行所需的文件（README / extras / index.remote.html 留在 main）
rm -rf "$STAGE"/assets "$STAGE"/__grok "$STAGE"/index.html "$STAGE"/christmas.html "$STAGE"/favicon.svg "$STAGE"/og.jpg
cp -R assets __grok "$STAGE/"
cp index.html christmas.html favicon.svg og.jpg "$STAGE/"

# Pages 落在子路径 oubuild.github.io/<repo>/ 下，绝对路径会被解析到用户根目录，必须改相对
# 注意：index.html 内含 NUL 字节（SSR 流里的 \u0000），macOS sed 会当二进制跳过，改用 Python 按字节替换
python3 - "$STAGE/index.html" <<'PY'
import sys
path = sys.argv[1]
blob = open(path, 'rb').read()
for old, new in [
    (b'="/assets/', b'="./assets/'),
    (b'="/__grok/', b'="./__grok/'),
    (b'="/christmas.html"', b'="./christmas.html"'),
    (b'="/favicon.svg"', b'="./favicon.svg"'),
]:
    blob = blob.replace(old, new)
open(path, 'wb').write(blob)
PY

git -C "$STAGE" add -A
git -C "$STAGE" commit -q -m "gh-pages 发布：站点文件 + 相对路径改写"
git -C "$STAGE" push -q origin HEAD:gh-pages

echo "已发布：https://oubuild.github.io/snowy-christmas/"

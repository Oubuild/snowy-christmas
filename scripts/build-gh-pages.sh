#!/usr/bin/env bash
# 构建并发布 gh-pages：把场景本体作为入口页发布
# 用法：./scripts/build-gh-pages.sh
set -euo pipefail

ROOT="$(git rev-parse --show-toplevel)"
cd "$ROOT"

STAGE="$(mktemp -d)"
trap 'git worktree remove --force "$STAGE" 2>/dev/null || rm -rf "$STAGE"' EXIT

# 非 detach：让 worktree 直接持 gh-pages 分支，提交后 ref 才跟着更新
# （detach 时 push 会推到旧 ref，静默 no-op，远端内容不变）
git worktree add -q "$STAGE" gh-pages

# 外壳页 index.html（React + iframe）的水合依赖 Grok 预览域名的前缀重写（bundle 里写死
# hostname 白名单），挂在 oubuild.github.io/<repo>/ 子路径下路由匹配不上，水合后渲染 Not Found。
# 所以公开入口直接用 christmas.html：单文件、无框架、零外部依赖，效果等同且可独立分享。
rm -rf "$STAGE"/index.html "$STAGE"/christmas.html "$STAGE"/favicon.svg "$STAGE"/og.jpg "$STAGE"/assets "$STAGE"/__grok
cp christmas.html "$STAGE"/index.html
cp christmas.html favicon.svg og.jpg "$STAGE/"

git -C "$STAGE" add -A
git -C "$STAGE" commit -q -m "gh-pages 发布：以单文件场景作为入口页"
git -C "$STAGE" push -q origin HEAD:gh-pages

echo "已发布：https://oubuild.github.io/snowy-christmas/"

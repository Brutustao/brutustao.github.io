#!/usr/bin/env bash
# publish.sh — 草稿发布工作流
# 用法: bash scripts/publish.sh "draft-filename" ["commit message"]
# 示例: bash scripts/publish.sh "我的新文章"

set -e

if [ -z "$1" ]; then
  echo "用法: bash scripts/publish.sh <draft-filename> [commit-message]"
  echo "示例: bash scripts/publish.sh \"我的新文章\""
  echo ""
  echo "可用草稿:"
  ls source/_drafts/ 2>/dev/null | sed 's/\.md$//' || echo "  (无草稿)"
  exit 1
fi

DRAFT="$1"
MSG="${2:-publish: $DRAFT}"

echo "=== 1/4 发布草稿: $DRAFT ==="
npx hexo publish "$DRAFT"

echo ""
echo "=== 2/4 生成静态页面 ==="
npx hexo generate

echo ""
echo "=== 3/4 提交变更 ==="
git add source/_posts/ source/_drafts/ public/
git diff --staged --stat
git commit -m "$MSG" || { echo "警告: git commit 失败或没有变更"; }

echo ""
echo "=== 4/4 推送到 GitHub ==="
git push

echo ""
echo "✓ 完成 — $DRAFT 已发布并推送"

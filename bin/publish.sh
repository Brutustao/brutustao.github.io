#!/usr/bin/env bash
# publish.sh — 草稿发布工作流
# 用法: bash scripts/publish.sh "draft-filename" ["commit message"]
# 示例: bash scripts/publish.sh "我的新文章"

set -e

if [ -z "$1" ]; then
  echo "用法: bash scripts/publish.sh <draft-filename> [commit-message]"
  echo ""
  echo "可用草稿:"
  ls source/_drafts/ 2>/dev/null | sed 's/\.md$//' || echo "  (无草稿)"
  exit 1
fi

DRAFT="$1"
MSG="${2:-publish: $DRAFT}"

echo "=== 1/4 发布草稿: $DRAFT ==="

# hexo publish 输出可能含中文，通过文件是否存在来判断
npx hexo publish "$DRAFT"

# 找到最新修改的 _posts 文件作为发布结果
POST_FILE=$(ls -t source/_posts/*.md 2>/dev/null | head -1)

if [ -z "$POST_FILE" ] || [ ! -f "$POST_FILE" ]; then
  echo "错误: 找不到发布的文件"
  exit 1
fi

echo "    → 文章: $POST_FILE"

# 插入 <!--more-->（如果还不存在）
if grep -q '<!--more-->' "$POST_FILE"; then
  echo "    → <!--more--> 已存在，跳过"
else
  # 定位 body 起始行（第二个 --- 之后的首个非空行）
  BODY_START=$(awk 'BEGIN{c=0} /^---/{c++;next} c==2 && NF{print NR;exit}' "$POST_FILE")

  if [ -n "$BODY_START" ]; then
    INSERT_AT=$((BODY_START + 4))
    TOTAL=$(wc -l < "$POST_FILE")
    if [ "$INSERT_AT" -le "$TOTAL" ]; then
      # 用 awk 在指定行后插入 <!--more-->
      awk -v n="$INSERT_AT" 'NR==n{print $0; print "<!--more-->"} NR!=n' "$POST_FILE" > "${POST_FILE}.tmp" && mv "${POST_FILE}.tmp" "$POST_FILE"
      echo "    → 已在前 5 行内容后插入 <!--more-->"
    else
      echo "    → 正文不足 5 行，跳过插入"
    fi
  fi
fi

echo ""
echo "=== 2/4 生成静态页面 ==="
npx hexo generate

echo ""
echo "=== 3/4 提交变更 ==="
git add source/_posts/ source/_drafts/
git diff --staged --stat
git commit -m "$MSG" || echo "    ⚠ 没有变更需要提交"

echo ""
echo "=== 4/4 推送到 GitHub ==="
git push

echo ""
echo "✓ 完成 — $DRAFT 已发布并推送"

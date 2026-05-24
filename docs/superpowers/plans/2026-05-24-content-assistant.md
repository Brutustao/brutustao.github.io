# Content Assistant Agent — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 创建一个多功能内容创作 skill，为 Hexo 博客提供写稿、润色、翻译三种能力，以单一 `.claude/skills/content-assistant.md` 文件作为统一入口。

**Architecture:** 单个 skill 文件，通过 YAML front matter 注册为 Claude Code skill。内部按功能组织为三个模式区块，agent 根据用户输入自动判断进入哪种模式。skill 引用项目 CLAUDE.md 中的写作规范（front matter 格式、`<!--more-->` 标签、文件路径约定）。

**Tech Stack:** Claude Code Skill System（markdown + YAML front matter）

---

## File Structure

| File | Responsibility |
|------|---------------|
| `.claude/skills/content-assistant.md` | Skill 定义文件，包含意图识别逻辑和三种模式的完整指令 |

此项目无需修改其他文件。skill 加载后可通过 `/content-assistant` 或自然语言触发。

---

### Task 1: 创建 content-assistant skill 文件

**Files:**
- Create: `.claude/skills/content-assistant.md`

- [ ] **Step 1: 创建 skill 文件及 front matter**

skill 文件以 YAML front matter 开头，包含 `name` 和 `description` 用于 skill 注册和自动匹配。

```markdown
---
name: content-assistant
description: 内容创作助手 — 写稿、润色、翻译。Use when the user wants to create, polish, or translate blog content.
---
```

保存文件：`.claude/skills/content-assistant.md`

- [ ] **Step 2: 添加意图识别与模式路由**

在 front matter 后添加意图识别区块，让 agent 根据用户输入自动选择模式。

```markdown
## 模式路由

根据用户输入的关键词自动判断模式：

| 关键词 | 模式 | 示例 |
|--------|------|------|
| 写、写稿、写文章、生成、创建、draft、草稿 | **写稿模式** | "帮我写一篇关于 xxx" |
| 润色、改、优化、polish、rewrite | **润色模式** | "润色这篇文章" |
| 翻译、translate、译文、双语 | **翻译模式** | "翻译成英文" |

如果无法判断，直接问用户需要哪种模式。
```

- [ ] **Step 3: 添加写稿模式指令**

```markdown
## 写稿模式

### 流程

1. 如果用户没有提供主题，先问用户想写什么主题
2. 问 2-3 个问题明确文章角度（偏入门还是进阶、有没有想强调的点）
3. 读取 `scaffolds/draft.md` 确认 front matter 格式
4. 生成草稿，写入 `source/_drafts/<slug>.md`

### Front matter 格式

```yaml
---
title: <文章标题>
date: <当前日期 YYYY-MM-DD HH:mm:ss>
tags:
  - <标签1>
  - <标签2>
categories: <分类>
---
```

- `tags` 根据文章内容自动推断 2-4 个相关标签
- `categories` 填写技术分类（如 `linux`、`python`、`vim`）
- `date` 使用当前日期时间

### 正文要求

- 正文第 5 行之前插入 `<!--more-->`（独占一行）
- 代码块必须标注语言类型：```python 而非 ```
- 默认篇幅 1500-3000 字
- 风格对齐项目已有文章：中文技术博客风格、实用导向、代码示例丰富
```

- [ ] **Step 4: 添加润色模式指令**

```markdown
## 润色模式

### 定位目标

- 如果用户指定了文件名，在 `source/_drafts/` 或 `source/_posts/` 下查找
- 如果用户直接粘贴了文本，对粘贴文本进行润色

### 润色维度

1. **语言**：去掉冗余表达、修正口语化措辞、统一术语翻译
2. **结构**：段落拆分或合并、检查小标题层级、`<!--more-->` 标签位置是否在第 5 行之前
3. **格式**：代码块语言标注、链接语法、列表格式

### 输出

- 若操作文件：直接修改文件内容，完成后告知用户修改了哪些地方
- 若粘贴文本：输出润色后的完整文本，并简要说明改动点

### 约束

- 保持原意，不改变技术内容的准确性
- 不动 YAML front matter 的字段名
```

- [ ] **Step 5: 添加翻译模式指令**

```markdown
## 翻译模式

### 流程

1. 识别源语言和目标语言
2. 读取目标文件（在 `source/_drafts/` 或 `source/_posts/` 下查找）
3. 翻译正文，写入新文件

### 保留不译

以下内容原样保留，不做翻译：
- YAML front matter（除了 `title` 字段可翻译）
- 代码块内容
- URL 链接
- 文件名
- 命令行示例

### 输出文件

- 双语版本命名：`source/_drafts/<slug>-en.md`（文件名加 `-en` 后缀）
- 在 front matter 的 `tags` 中追加 `en` 标签
- `<!--more-->` 标签位置与原文对齐

### 术语约束

- 技术术语使用中文技术圈的惯用译法（如 "function" → "函数"，"variable" → "变量"）
- 代码注释一并翻译，代码本身不改
```

- [ ] **Step 6: 添加通用约束**

```markdown
## 通用约束

- 操作文件后**不自动提交 git**。告知用户文件已写入，由用户决定何时提交
- 如果用户指定的文件不存在，提示文件路径错误，不要静默创建
- 写稿前必须检查 `scaffolds/draft.md`，确保 front matter 字段一致
- 所有操作都在当前工作目录（Hexo 项目根目录）进行
```

- [ ] **Step 7: 验证 skill 文件可用**

运行：将 skill 文件放到正确位置后，输入 `/content-assistant 帮我写一篇测试文章`

预期：agent 加载 content-assistant skill，进入写稿模式，询问主题。

- [ ] **Step 8: 提交**

```bash
git add .claude/skills/content-assistant.md
git commit -m "feat: 添加 content-assistant 内容创作 skill

写稿、润色、翻译三种模式，统一入口，自动意图识别。

Co-Authored-By: Claude Opus 4.7 <noreply@anthropic.com>"
```

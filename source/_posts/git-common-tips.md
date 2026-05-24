---
title: Git 常用技巧
date: 2026-05-24 23:58:00
tags:
  - git
  - 版本控制
categories: tools
---

熟练使用 Git 是现代开发者的基本功。但大多数人只停留在 `add`、`commit`、`push` 三板斧，遇到问题就去搜索引擎复制粘贴。

版本控制这件事，用得对能省一半开发时间，用得不对就是一个让人提心吊胆的黑盒子。无论你刚入门还是用了好几年，总有一些技巧能让你眼前一亮。

<!--more-->

这篇文章整理了从日常效率到紧急救火的一整套 Git 技巧，从基础别名到 bisect 二分排查，覆盖日常高频场景。

## 基础效率

### 别名（Alias）

Git 命令偏长，敲多了手累。把高频命令映射成短别名：

```bash
git config --global alias.co checkout
git config --global alias.br branch
git config --global alias.ci commit
git config --global alias.st status
git config --global alias.lg "log --oneline --graph --all"
```

最后一条 `git lg` 特别好用 — 它用图形化方式展示分支历史，一目了然。

### 彩色输出

让 diff 和 status 的输出更可读：

```bash
git config --global color.ui auto
```

### 全局忽略文件

有些文件根本不需要进版本控制 — `.DS_Store`、`Thumbs.db`、IDE 配置。建一个全局 gitignore：

```bash
git config --global core.excludesfile ~/.gitignore_global
```

然后把通用忽略规则写进 `~/.gitignore_global`，所有项目共享，不用每个仓库配一遍。

## 日志与溯源

### 好看的日志

`git log` 默认输出太啰嗦。更实用的格式：

```bash
# 一行一个提交，带 author 和相对时间
git log --oneline --decorate --graph --all

# 查一个人的提交
git log --author="张三" --since="2026-01-01"

# 查一段代码是谁写的、什么时候改的
git log -p -S "某个函数名"
```

最后一个 `-S` 选项是神器 — 它搜索所有 diff 里出现过某个字符串的提交，用来定位某个功能是什么时候引入或删除的。

### git blame 的正确用法

`git blame` 不是让你甩锅的，是帮你理解代码上下文的：

```bash
# 忽略空白改动
git blame -w file.py

# 只看某几行
git blame -L 10,50 file.py
```

## 暂存与切换

### 交互式暂存

改了一堆文件，只想提交其中几个？别用 `git add .`：

```bash
git add -p
```

它会逐块（hunk）问你：这个改动加不加？你可以回答 `y`（加）、`n`（跳过）、`s`（再拆小块）。给每次提交精准控制范围。

### stash 的正确用法

做到一半需要切分支修 bug：

```bash
# 暂存所有未提交的改动
git stash

# 修完 bug 切回来，恢复现场
git stash pop

# 看看攒了多少 stash
git stash list

# 给 stash 加个备注，否则过两天就忘了
git stash push -m "WIP: 重构用户模块"
```

## 回滚与修复

这是真正"救火"的部分。

### 改最后一次提交

```bash
# 补充漏掉的文件
git add forgotten-file.txt
git commit --amend --no-edit

# 修改提交信息
git commit --amend -m "新的提交信息"
```

**注意**：如果已经 push 了，amend 之后需要 `git push --force-with-lease`，且只在个人分支上这样做。

### 撤销工作区改动

```bash
# 单个文件
git checkout -- file.txt

# 所有文件
git checkout -- .
```

### 撤销暂存区

```bash
git reset HEAD file.txt
```

### 撤销已提交（但未 push）

```bash
# 撤销最近一次提交，改动回到工作区
git reset --soft HEAD~1

# 撤销最近一次提交，改动回到暂存区
git reset HEAD~1

# 彻底丢弃最近一次提交的所有改动
git reset --hard HEAD~1
```

`--soft`、`mixed`（默认）、`--hard` 的区别建议在测试仓库里亲手试一遍，比看文档直观得多。

### reflog — 最后的救命稻草

误操作 `git reset --hard` 之后发现代码没了？别慌：

```bash
git reflog
```

你会看到所有 HEAD 移动的记录，找到回滚前的那个 commit hash，然后：

```bash
git reset --hard <那个hash>
```

只要没执行过 `git gc`，reflog 默认保留 90 天，基本够你后悔一轮。

## 分支与合并

### 干净的提交历史

用 rebase 代替无意义的 merge commit：

```bash
# 你的分支 base 在 main 的一个旧提交上
# 把 main 的最新代码合过来，但不要那条 merge commit
git checkout feature-branch
git rebase main
```

**黄金法则**：只 rebase 还没 push 的提交。已经 push 的提交 rebase 会让同事恨你。

### 挑樱桃（cherry-pick）

只想要某个分支上的某一个提交：

```bash
git cherry-pick <commit-hash>
```

常用于：修了一个 bug 需要同步到 release 分支，但不想把其他不相关的改动带过去。

### 合并多个提交（squash）

用交互式 rebase 把分散的提交压成一条干净的：

```bash
git rebase -i HEAD~3
```

在弹出的编辑器里，把后两条前面的 `pick` 改成 `squash`（或简写 `s`），保存退出，三条提交就合成一条了。

### 二分查找 bug（bisect）

不知道哪个提交引入了 bug？让 Git 帮你二分查找：

```bash
git bisect start
git bisect bad HEAD           # 当前版本有问题
git bisect good v1.0          # v1.0 是好的
```

Git 会自动切到两个版本的中间点，你手动测试后告诉它 `git bisect good` 或 `git bisect bad`。经过 log2(n) 次测试就能定位到引入问题的那个提交。

```bash
# 找到后结束 bisect
git bisect reset
```

## 小结

| 场景 | 命令 |
|------|------|
| 随手记改动 | `git commit --amend` |
| 改一半切分支 | `git stash` / `git stash pop` |
| 挑一个提交 | `git cherry-pick` |
| 整理提交历史 | `git rebase -i` |
| 找出谁写的 | `git blame -w` |
| 救命 | `git reflog` |
| 二分定位 bug | `git bisect` |

Git 的命令行设计不算优雅，但胜在强大且稳定。不需要记住所有命令 — 记住"Git 大概能做这件事"，具体参数需要时再查就行。

# Mooncakes 发布前准备清单

> 状态：准备材料，未执行任何发布操作。
> 说明：本文件为本地检查清单，不含登录、上传或发布动作。

## 包结构确认

- **库包**：`H-WEIL/moon-conventional-commit`（根包）
  - 公开 API：`parse`、`is_breaking`、`stringify`、`to_json_string`、`is_valid`、`footers_of`、`breaking_description`、`ParseError::diagnostic`、`Diagnostic::render`
- **CLI 逻辑包**：`H-WEIL/moon-conventional-commit/cli`
  - 纯逻辑，可测试，不依赖平台 API
- **可执行入口**：`H-WEIL/moon-conventional-commit/cmd/main`
  - 仅处理 `@env.args()`、`@env.exit()` 等平台能力

## moon.mod 信息

```
name = "H-WEIL/moon-conventional-commit"
version = "0.1.0"
license = "Apache-2.0"
description = "Conventional Commits parser with structured diagnostics for CI and AI agents"
keywords = ["conventional-commits", "parser", "ci", "agent", "diagnostics"]
```

检查项：

- [x] 名称与 GitHub 仓库一致
- [x] 版本与 CHANGELOG 一致
- [x] 许可证 Apache-2.0，LICENSE 文件存在
- [x] 描述与关键词已填写
- [x] preferred_target = wasm

## 发布前文件检查

- [x] README.md：快速开始、API、CLI 用法
- [x] LICENSE：Apache-2.0 全文
- [x] CHANGELOG.md：版本变更记录
- [x] CONFORMANCE.md：规范一致性报告
- [x] DEVLOG.md：开发记录
- [x] SKILL.md：工具调用说明
- [x] 无外部运行时依赖（CLI 依赖 core/env）
- [ ] 发布前清理 `_build/` 与 `*.mbti`（当前本地存在，已被 `.gitignore` 排除，不纳入版本控制）

## 本地发布前验证命令

```
moon check --deny-warn
moon test --deny-warn
moon test --target all
moon fmt --check
moon build
moon build --target native
```

2026-12-10 候选版实测结果为 101/101 测试在 wasm / wasm-gc / js / native 四目标通过（debug 与 release 均通过）。

## 仍需项目负责人完成的步骤

1. 审查本地修改，决定提交分组
2. 执行 `git add` / `git commit`（本阶段未执行）
3. 推送到 GitHub（本阶段未执行）
4. 登录 Mooncakes 账号
5. 按 Mooncakes 流程发布包
6. 验证发布后的包可被第三方依赖

## 已知限制

- CLI 标准输入（stdin）未实现：MoonBit 同步 API 不提供 stdin 读取；已提供 `--from-env` 环境变量输入作为替代
- CLI 文件读取（`--file`）未实现：文件读取 API 为 async，引入会显著增加复杂度并影响多目标兼容
- 上述限制已在 README 如实记录，未标记为已完成

# 开发前基线记录

> 日期：2026-12-06
> 工作目录：`deliverables/moon-conventional-commit-git/`（B 目录）
> 用途：后续开发任务书阶段零的可追踪基线
> 说明：本文件为新增未跟踪文件，仅作开发记录，不提交

## Git 状态

- **HEAD Commit SHA**：`4403a29bc58cb1a84eafcac8dd017d6ad60941b6`
- **当前分支**：`main`
- **工作区状态**：干净（`git status --short` 无输出）
- **暂存区状态**：无暂存（`git diff --cached --stat` 无输出）
- **最近提交**：`docs: add development log and agent skill description`（2026-12-06 11:44:30 +0800，H-WEIL <381698252@qq.com>）
- **远程仓库**：`https://github.com/H-WEIL/moon-conventional-commit.git`
- **提交总数**：24

## 工具链

- **moon**：`0.1.20261126 (ccd306a 2026-11-26)`
- **moonc**：`v1.0.0-rc1+3c0520448`
- **安装位置**：`~/.moon/bin/`

## 开发前验证结果

- `moon check --deny-warn`：退出码 0
- `moon fmt --check`：退出码 0
- `moon test --deny-warn`：`Total tests: 22, passed: 22, failed: 0`
- `moon test --target all`：wasm / wasm-gc / js / native 各 22/22

## 原有测试分布

- `test/official_test.mbt`：8 个
- `test/edge_test.mbt`：7 个
- `test/breaking_test.mbt`：4 个
- `test/property_test.mbt`：3 个
- **合计**：22 个

## 原有功能清单

**L0 核心解析**
- header：type / scope / `!` / description
- body：空行后多段文本收集
- footer：`: ` 与 ` #` 分隔符、多行 value（依赖缩进）
- breaking：`!` 标记或 `BREAKING CHANGE` / `BREAKING-CHANGE` 页脚

**L1 结构化诊断**
- 六类 ParseError：EmptyMessage、MissingType、MissingColonSpace、EmptyDescription、UnclosedScope、InvalidFooter
- 每条诊断含 line / column / offset / expected / actual / hint
- `ParseError::diagnostic()` 与 `Diagnostic::render()`

**L2 规范一致性**
- 8 个规范示例测试夹具 + 边界测试 + 属性测试
- `CONFORMANCE.md` 条款映射

**L3 Agent 输出**
- `to_json_string` 输出 kind / scope / breaking / description / body / footers
- 手写 JSON 转义（引号、反斜杠、换行、回车、制表符）

**公开 API（README 6 个）**
- `parse`、`is_breaking`、`stringify`、`to_json_string`、`ParseError::diagnostic`、`Diagnostic::render`

**其他 pub 辅助函数（13 个）**
- `Header::is_breaking`、`collect_body`、`diag`、`hint_*`（6 个）、`invalid_footer_error`、`has_breaking_footer`、`parse_footers`、`parse_header`

**CLI**
- `cmd/main` 预设 5 个示例，无真实用户输入

## 已确认的待修复问题（待源码审查与测试复现）

1. Body 中含 `: ` 的普通文本被误判为 Footer（`is_footer_start` 仅靠冒号判断）
2. JSON 转义未覆盖 `\b`、`\f` 及 U+0000–U+001F 控制字符
3. `UnclosedScope` 诊断的 `actual` 字段为空
4. 非规范输入宽松接受（`feat:x`、`feat!(api): x`）

## 待验证的潜在问题

- Footer token 合法性、无缩进续行、重复 token
- Breaking Change 多行描述、大小写规则、正文误识别
- Header 空 Scope、括号位置异常、Unicode 诊断位置
- `parse` 与 `stringify` 往返一致性（多行 body / footer）
- JSON 空值、可选字段、错误诊断对象

## 本阶段计划新增功能

1. 规范一致性修复（Body/Footer 边界、多行 Footer、Breaking Change、Header 诊断）
2. JSON 序列化增强（控制字符转义、标准库评估）
3. 可接收真实输入的 CLI（parse / lint / format / --help / --version）
4. 公开 API 便捷方法与库集成示例
5. 真实应用集成示例（Git Hook / GitHub Actions / 语义化版本建议）
6. 自动化测试扩充（新增 ≥30 个，总数 ≥52）
7. CI 与 Mooncakes 发布前准备
8. 文档与开发成果报告

## CLI 技术前提（已实测）

- `@env.args()`：返回 `Array[String]`，含程序路径与参数，native 目标可用
- `@env.exit(code : Int32)`：可控制退出码，native 目标实测有效
- `@env.current_dir()`：返回 `String?`
- `@env.get_env_var` / `get_env_vars`：环境变量读取
- `@io.read_line()`：需 import `@io`，stdin 能力待进一步验证
- native 可执行文件可通过 `moon build --target native` 生成

## 基线约束

- 本阶段不执行 `git add` / `commit` / `push`
- 不修改远程仓库、不创建 Release、不发布 Mooncakes
- HEAD 保持 `4403a29`
- 所有修改保留在工作区

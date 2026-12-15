# Mooncakes 发布前准备清单

> 状态：准备材料，未执行任何发布操作。
> 说明：本文件为本地检查清单，不含登录、上传或发布动作。

## 包结构确认

- **库包**：`H-WEIL/moon-conventional-commit`（根包）
  - 公开 API：`parse`、`is_breaking`、`stringify`、`to_json_string`、`error_to_json_string`、`is_valid`、`footers_of`、`breaking_description`、`ParseError::diagnostic`、`Diagnostic::render`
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
- [ ] 发布前用 `moon package --list` 核对文件，确认包含 `LICENSE`、`THIRD_PARTY_LICENSES.md`、`README.md` 和源码，排除 `_build/` 与 `*.mbti`。

## 本地发布前验证命令

```
moon check --deny-warn
moon test --deny-warn
moon test --target all
moon fmt --check
moon build
moon build --target native
moon package --list
moon package
```

2026-12-14 在 `71ed02b` 上复测，wasm、wasm-gc、js、native 的 debug 和 release 均通过 101 项测试。用 `moon package` 生成的 0.1.0 压缩包包含 43 个文件，已核对项目许可证、第三方署名、源码及测试夹具。注册表预检仍需登录。

申报后候选包使用 `moon package --frozen`。在仓库外解压 ZIP，将解压模块与全新消费者加入同一个 `moon.work`，再在消费者目录运行 `moon run --frozen --target wasm .`。用公开 API 验证解析、正文与尾注判定和错误序列化。归档清单、哈希及复测步骤见本地离线开发验收报告。注册表安装使用下节流程验证。

## 仍需项目负责人完成的步骤

1. 确定验收版本，记录公开提交 SHA 和同一提交的 CI 结果，核对模块名、版本和更新记录。
2. 使用有权发布 `H-WEIL` 命名空间的账号运行 `moon login`，登录后执行 `moon publish --dry-run`。
3. 预检通过后，由负责人执行 `moon publish` 并保留版本页面链接。
4. 在空白消费项目中添加所发布的版本，导入根包，调用 `parse` 验证标题及破坏性变更标记。保存安装和运行结果。

## 已知限制

- CLI 标准输入（stdin）未实现：MoonBit 同步 API 不提供 stdin 读取；已提供 `--from-env` 环境变量输入作为替代
- CLI 文件读取（`--file`）未实现：文件读取 API 为 async，引入会显著增加复杂度并影响多目标兼容
- 上述限制已在 README 如实记录，未标记为已完成

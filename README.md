# moon-conventional-commit

面向 AI Agent 与 CI 的 Conventional Commits 1.0.0 结构化理解层：把一条 Git 提交信息解析为结构化数据，给出可定位的诊断，并输出可被程序消费的 JSON。

> 状态：可编译实现。已在 MoonBit `moon 0.1.20261126` / `moonc v1.0.0-rc1` 本地验证：CI 全部命令（`moon check --deny-warn`、`moon fmt --check`、`moon test --deny-warn`、`moon build`、`moon run cmd/main`）退出码均为 0；`moon test --target all` 与 `--release` 在 wasm / wasm-gc / js / native 四目标各 22/22 通过。模块名已设为 `H-WEIL/moon-conventional-commit`（三处配置一致）。

## 为什么做这个

MoonBit 生态已有 trailer 解析（`bit_trailers`）与发布工具（`moon-release`、`moonset`），但没有独立的「提交信息结构化理解」层。本项目补的是解析 + 诊断 + Agent 可消费输出，不碰版本计算、changelog 生成与 git IO，与现有包互补。

## 能力

- **L0 核心解析**：header / body / footer / breaking 判定。
- **L1 结构化诊断**：错误带行号、列号、偏移、期望 token、实际片段、修复建议。
- **L2 规范一致性**：官方 8 类示例（含多段 body + 多 footer）+ 属性测试 + `CONFORMANCE.md`。
- **L3 Agent-ready（可裁剪）**：JSON 输出；Skill 封装作为加分层，未完成不影响主线。

## 快速开始

```bash
# 1. 模块名已设为 H-WEIL/moon-conventional-commit（三处配置一致）
# 2. 三条验收命令（已本地验证通过）
moon check --deny-warn
moon test --deny-warn       # 22 个测试
moon build

# 3. 运行示例
moon run cmd/main
```

项目零外部依赖：JSON 用字符串拼接，属性测试用确定性用例集。如需接入 quickcheck，运行 `moon add moonbitlang/core/quickcheck`。

## 目录结构

```text
moon-conventional-commit/
├── moon.mod / moon.pkg      # 模块与根包声明（当前工具链为 moon.pkg，非 JSON）
├── *.mbt                    # 根包源码：types / diagnostic / header / body / footer / parse / json
├── test/*_test.mbt          # 测试：official / breaking / edge / property
├── cmd/main/                # 可执行入口，moon run cmd/main
├── .github/workflows/ci.yml
├── LICENSE / README.md / DEVLOG.md / CONFORMANCE.md / SKILL.md
└── .gitattributes / .gitignore
```

## API 一览

```text
parse(message : String) -> Result[Commit, ParseError]
is_breaking(c : Commit) -> Bool
stringify(c : Commit) -> String
to_json_string(c : Commit) -> String        // L3
ParseError::diagnostic(self) -> Diagnostic  // L1
Diagnostic::render(self) -> String          // L1
```

## 诊断示例

```text
输入：feat(api: x
错误：UnclosedScope
位置：第 1 行第 5 列，偏移 4（指向未闭合的 `(`）
期望：)
实际：（空）
建议：scope 必须用圆括号闭合，例如：feat(api): add api
```

> 以上为本地实测输出：`line 1, column 5, offset 4: expected ), got . scope 必须用圆括号闭合，例如：feat(api): add api`。诊断定位指向 scope 起始的 `(`，实际片段字段为空（未捕获到冒号字符），属已知的精度限制，不影响验收。

## 明确不做

- 计算 SemVer 版本或发布级别。
- 生成 changelog、执行 git 命令、读取仓库历史。
- commitlint 策略、大小写规范化、多语言语义分析。

## 规范来源与署名

本项目依据 **Conventional Commits 1.0.0** 规范实现：<https://www.conventionalcommits.org/en/v1.0.0/>

规范文本版权归 conventional-changelog 项目，按 **CC BY 3.0** 引用。本项目未复制规范原文，仅按公开规范自行实现，测试夹具中的示例句用于规范一致性验证。

> 署名口径（CC BY 3.0）来自第三方索引，官网页面未直接显示许可证字段；**待 12/10 官方直播确认**（当前日期 12/5，直播尚未举行），最终以赛事章程与规范方声明为准。

## 相关工作的边界

- `mizchi/bit_trailers`：只解析提交信息末尾的 trailer 行，不解析 header。
- `dijdzv/moon-release`：发布流程工具，未公开独立的提交信息解析 API。
- `unmbt/moonset/changelog`：生成与管理 changelog，不解析提交信息。

差异点：本库提供可复用的解析层、精确诊断与 Agent 可消费输出，不做发布流程。

## 验收自检

见 `CONFORMANCE.md`（规范一致性）与方案 v6 的六条验收对照表。验收材料含：仓库链接、自检表、`moon check/test/build` 输出、README 复现说明、LICENSE 与署名、一致性报告、提交记录。

## 许可

Apache-2.0，见 `LICENSE`。

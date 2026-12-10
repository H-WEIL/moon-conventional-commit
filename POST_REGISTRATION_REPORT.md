# 后续开发成果报告

> 日期：2026-12-06（2026-12-08 第九轮复验后更新测试规模与缺陷清单）
> 工作目录：`deliverables/moon-conventional-commit-git/`（B 目录）
> 依据：后续开发任务书及补充指令
> 状态：本地开发完成，等待项目负责人审查
> 重要：本阶段未执行 `git add` / `commit` / `push`，未修改远程仓库，未发布任何软件包

## 1. 开发基线

- **基线 Commit SHA**：`4403a29bc58cb1a84eafcac8dd017d6ad60941b6`
- **开发日期**：2026-12-06
- **工作目录**：B 目录（A 目录未修改、未同步）
- **开发前工作区**：干净（`git status --short` 无输出）
- **开发前暂存区**：无暂存
- **开发前测试**：22 个测试全部通过；四目标各 22/22
- **工具链**：moon 0.1.20261126 / moonc v1.0.0-rc1
- **开发前功能**：L0 核心解析、L1 结构化诊断、L2 规范一致性（8 个规范示例测试夹具）、L3 JSON 输出、预设示例程序
- **基线记录**：`DEV_BASELINE.md`

## 2. 新增功能

### 2.1 完整 CLI 工具（重点新增）

**技术方案**：拆为 `cli/` 纯逻辑包与 `cmd/main/` 平台入口；CLI 复用核心 API，不重复解析逻辑。

**命令**

- `parse <message> [--json]`：解析并输出人类可读或 JSON 结果
- `lint <message>`：校验规范性，失败输出诊断
- `format <message>`：输出规范化提交文本
- `demo`：无需输入的一键可运行原型，展示解析、破坏性判定、JSON 与归一化
- `--help` / `--version`：帮助与版本
- `--from-env`：从 `MOON_CC_MESSAGE` 环境变量读取消息

**退出码**：0 成功，1 提交信息不合规，2 参数错误或运行异常。

**涉及文件**：`cli/cli.mbt`、`cli/cli_test.mbt`、`cli/moon.pkg`、`cmd/main/main.mbt`、`cmd/main/moon.pkg`

**使用方式**

```
moon run cmd/main -- parse "feat(api): add endpoint"
moon run cmd/main -- lint "fix: resolve error"
moon build --target native
./_build/native/debug/build/cmd/main/main.exe --help
```

### 2.2 便捷公开 API

- `is_valid(message) -> Bool`：提交信息合法性判断
- `footers_of(c) -> Array[Footer]`：footer 列表访问
- `breaking_description(c) -> String?`：破坏性变更描述

原有 6 个核心 API 与 13 个 pub 辅助函数全部保留，无破坏性变更。新增上述 3 个便捷 API；
另将 3 个 footer 内部函数（`is_valid_footer_token`、`parse_footer_line`、`is_footer_start`）导出为 `pub`，
其中 `is_valid_footer_token` 供测试包直接验证 token 规则。当前根包 `pub fn` 共 26 个。

**涉及文件**：`parse.mbt`

### 2.3 集成示例

- **Git Hook**：`examples/git-hooks/commit-msg`，校验提交信息，不自动安装
- **GitHub Actions**：`examples/github-actions/commit-lint.yml`，参考工作流，放在 examples 下不自动启用
- **语义化版本建议**：`examples/semver/`，按 Breaking Change / feat / fix 给出 major/minor/patch 建议
- **第三方库调用**：`examples/library-usage/`，验证核心库可独立使用

### 2.4 发布前准备

- `THIRD_PARTY_LICENSES.md`：第三方许可与署名声明（CC BY 3.0 正文 + 署名四要素）
- `CHANGELOG.md`：版本变更记录
- `PUBLISH_PREP.md`：Mooncakes 发布前清单与未完成步骤
- 未执行任何发布或登录操作

## 3. 缺陷修复

### 3.1 Body 中冒号文本被误判为 Footer

- **复现**：`feat: x\n\nThis is a normal body: extra details.` → footers 数量异常
- **原因**：`is_footer_start` 仅检查 `: ` 或 ` #`，不校验 token 合法性
- **修复**：按规范第 9 条实现 token 校验（字母数字连字符，BREAKING CHANGE 例外），判断函数移至 footer.mbt 供 body.mbt 复用
- **回归测试**：`test/regression_test.mbt` REPRO1、`test/expanded_test.mbt` 多条

### 3.2 JSON 控制字符转义不完整

- **复现**：含 `\b`、`\f`、U+0000–U+001F 的输入生成非法 JSON
- **原因**：`json_escape` 仅处理引号、反斜杠、换行、回车、制表符
- **修复**：补充 `\b`、`\f` 与 `\\uXXXX` 控制字符转义；`hex4` 用字符串数组查表实现（Char 转换方案产生乱码，已废弃）
- **回归测试**：REPRO2、`json escapes null control char`、`json escapes backspace and formfeed`
- **验证**：CLI 输出经 `od` 确认 `\u0001` 正确生成，非乱码

### 3.3 UnclosedScope 的 actual 字段为空

- **复现**：`feat(api: x` 诊断为 `got `（空）
- **修复**：actual 填入未闭合 scope 片段（如 `(api`）
- **回归测试**：REPRO3

### 3.4 非规范输入被宽松接受

- **复现**：`feat:x`、`feat!(api): x` 均返回 Ok
- **修复**：按规范第 1、5 条校验冒号后空格；按第 13 条校验 `!` 位置
- **回归测试**：REPRO4、REPRO5

### 3.5 多行 Footer 与 token 边界

- **修复**：value 终止依赖下一个合法 footer token/separator（规范第 10 条），支持无缩进续行、重复 token、value 内含冒号
- **回归测试**：`test/expanded_test.mbt` 多行 Footer 段落

### 3.6 诊断列号口径不一致

- **复现**：`feat:x` 报 `column 6, offset 4`（列号比偏移多 2）；而 `feat(api: x`、`: x`、`feat: `、空消息四类为 `column = offset + 1`
- **原因**：`parse_header` 的缺空格分支把列号写成 `after_colon + 1`（即 `colon + 2`），与其余四类的 `offset + 1` 口径不一致
- **修复**：改为 `colon + 1`；`offset`、`actual`（自冒号起切片）保持不变，三者重新对齐
- **回归测试**：`test/regression_test.mbt` REPRO8（对五类错误逐一断言 `column == offset + 1`）
- **影响面**：`feat:x` 第 6 列 → 第 5 列；`中文:x` 第 4 列 → 第 3 列；其余诊断输出不变

### 3.7 `--from-env` 与位置参数被静默拼接

- **复现**：`moon-cc parse "feat: pos" --from-env --json` 且 `MOON_CC_MESSAGE="feat: env"`，退出码 0，`description` 为 `"pos feat: env"`——两条消息被空格拼接成一条错误输入并被视为合法
- **原因**：`cmd/main` 把环境变量消息 `push` 到位置参数之后，未处理两个输入源并存
- **修复**：新增 `cli::dispatch_with_env`，把输入源解析收进 CLI 逻辑层——环境变量优先、丢弃位置参数中的消息词（保留子命令与其它选项）；`--from-env` 而环境变量缺失时返回退出码 2 并说明原因，不再报“提交信息不能为空”
- **回归测试**：`cli/cli_test.mbt` 三条（优先级、缺失环境变量、未带 flag 时忽略环境变量）
- **平台层简化**：`cmd/main/main.mbt` 只负责读取参数与环境变量，决策全部在可测试的纯逻辑层

### 3.8 破坏性标记后缀被静默丢弃

- **复现**：`feat(api)! : x` 解析为 `breaking = false`，`format` 输出 `feat(api): x`；`feat(api)!x: y` 连 `x` 一起丢弃；`feat(api) !: x` 接受非法空白；`feat(api)!!: x` 丢弃多余 `!`。
- **原因**：scope 分支取首个 `)` 后直接 `core = slice(core, 0, open)`，`)` 与 `:` 之间的文本被整体丢弃；末尾 `!` 的消费也未检查前一个字符是否为空白。
- **修复**：`)` 与 `:` 之间只允许空串或紧邻的 `!`；`!` 前不得有空白；多余 `!` 与其他后缀拒绝。已记录的多重 scope 形态 `feat(a)(b): x` 保留。
- **回归测试**：REPRO16（6 个拒绝用例 + 3 个合法边界）。

### 3.9 Footer 空行后的文本被静默丢弃

- **复现**：`feat: x\n\nRefs: 1\n\ntrailing paragraph` 经 `format` 输出仅剩 `feat: x\n\nRefs: 1`，`trailing paragraph` 消失；续行的缩进也被抹掉。
- **原因**：`parse_footers` 把空行当作 footer 段终止符并立即 flush，后续非 footer 行因 `current = None` 被丢弃；而 `collect_body` 已在前一条 footer 处停止，导致该段既不进 body 也不进 footers。
- **修复**：按规范第 10 条，空行属于 value；空行先挂起，遇到续行时按数量补回，续行保留原始缩进，尾部空行在遇到下一条 footer 或结束时丢弃。
- **回归测试**：REPRO17。

### 3.10 BREAKING CHANGE 的 ` #` 分隔符与空 value footer

- **复现**：`BREAKING CHANGE #1` / `BREAKING-CHANGE #9` 被解析为破坏性 footer（`breaking = true`），但规范第 12 条要求冒号加空格；`Refs #` 生成空 value footer，与 `Refs: ` 视为 body 的策略不一致。
- **原因**：`find_footer_separator` 对 `BREAKING CHANGE` 未限制分隔符；`parse_footer_line` 未校验 value 非空。
- **修复**：`BREAKING CHANGE` / `BREAKING-CHANGE` 仅接受 `: `；` #` 形式按 body 保留；空 value 不构成 footer。
- **回归测试**：REPRO18。

## 4. 开发前后对比

| 对比项目 | 开发前 | 开发后 |
| --- | --- | --- |
| 自动化测试数量 | 22 | 95 |
| 测试通过数量 | 22 | 95 |
| 规范一致性 | 22/22，含已知边界缺陷 | 95/95；已修复缺陷均有回归用例（`REPRO1`–`REPRO20`） |
| JSON 序列化 | 5 类转义，控制字符缺失 | 完整转义，标准解析器可读取 |
| CLI 能力 | 预设 5 示例，无输入 | 完整 CLI，4 子命令（parse/lint/format/demo）+ help/version + 退出码 |
| Git Hook 集成 | 无 | 示例已提供 |
| CI 集成 | 测试 CI | 另附 commit-lint 示例 |
| 编译目标验证 | 四目标 22/22 | 四目标 95/95 |
| Mooncakes 发布准备 | 无 | 清单与 CHANGELOG 已备 |

## 5. 文件变更清单

### 修改文件（历史快照 16 个；截至 2026-12-08 当前 19 个）

```
.gitattributes           |   5 ++
CONFORMANCE.md           |  41 ++++++++++--
DEVLOG.md                | 104 +++++++++++++++++++++++++++++++
README.md                |  58 ++++++++++++++---
SKILL.md                 |  12 ++--
body.mbt                 |  21 +------
cmd/main/main.mbt        |  43 +++++++------
cmd/main/moon.pkg        |   3 +-
diagnostic.mbt           |   5 ++
footer.mbt               | 165 ++++++++++++++++++++++++++++++++++++-------------
header.mbt               |  75 ++++++++++++++++++----
json.mbt                 |  26 +++++++-
lib.mbt                  |  15 +++--
parse.mbt                |  34 +++++++++-
test/breaking_test.mbt   |   3 +-
test/official_test.mbt   |  16 ++++-
16 files changed, 500 insertions(+), 126 deletions(-)
```

> 以上为截至 2026-12-07 内容校验轮结束时的统计，含 CRLF 与前导空白两处缺陷修复、3 条回归测试，以及初审驳回后的署名修正（`test/official_test.mbt` 新增 3 行来源署名注释、自撰句替换）。
> 另有 `.github/workflows/ci.yml`（增加 demo/示例运行步骤）、`LICENSE`（补齐版权行）与
> `types.mbt`（`Diagnostic::render` 对空 `actual` 输出 `(empty)` 占位）在后续轮次修改，未列入上表；
> 三者加上表 16 项即当前 19 个已修改文件。
> 截至 2026-12-08 16:14 实测当前工作区：`19 files changed, 1051 insertions(+), 144 deletions(-)`。

### 新增未跟踪文件（截至 2026-12-08：22 个文件，按用途归并为下列 11 条）

> 不含临时校验脚本（`_verify_all.py`、`_e2e21.py`、`_probe_round4.py` 等，交付前删除），不纳入交付。

- `CHANGELOG.md`：版本变更记录
- `DEVELOPMENT.md`：开发历程与 AI 使用说明
- `DEV_BASELINE.md`：开发前基线记录
- `POST_REGISTRATION_REPORT.md`：本报告
- `PUBLISH_PREP.md`：Mooncakes 发布前清单
- `THIRD_PARTY_LICENSES.md`：第三方许可与署名声明
- `cli/`：CLI 逻辑层、20 条 CLI 测试与包声明
- `examples/`：Git Hook、GitHub Actions、library-usage、semver（含 `cmd/main` 可执行入口）
- `test/expanded_test.mbt`：扩充边界测试（24 个，含 CRLF 回归）
- `test/library_api_test.mbt`：库 API 集成测试（3 个）
- `test/regression_test.mbt`：缺陷回归测试（19 个，`REPRO1`–`REPRO20`，编号跳过 `REPRO12`）

### 删除文件

无。

### 生成物清理

`_build/` 与 `pkg.generated.mbti` 均为工具链生成物，已由 `.gitignore` 排除，未纳入版本控制与交付清单；本地保留 `_build/` 仅用于重复验证。
## 6. 验证结果

### 实际执行命令与结果

- `moon check --deny-warn`：退出码 0
- `moon fmt --check`：退出码 0（执行 `moon fmt` 后通过）
- `moon test --deny-warn`：`Total tests: 95, passed: 95, failed: 0`
- `moon test --target all`：wasm / wasm-gc / js / native 各 95/95
- `moon test --target all --release`：四目标各 95/95
- `moon build`：wasm 构件生成成功
- `moon build --target native`：native 可执行文件生成成功
- CLI 端到端：`parse`、`lint`、`format`、`--help`、`--version`、`--json`、`--from-env`、退出码 0/1/2 全部验证

### 未验证事项

- 远程 GitHub Actions：主工作流 `.github/workflows/ci.yml` 已在远程运行 1 次并通过（提交 `4403a29`，旧版工作流，无 demo/示例步骤）；`examples/github-actions/commit-lint.yml` 为参考工作流，未启用、未运行
- `moon runwasm` 调用：Skill 加分层，未在本阶段验证
- Mooncakes 实际发布：明确不在授权范围

## 7. 已知限制

- **CLI stdin 与文件读取未实现**：MoonBit 同步 API 无 stdin；文件读取需 async。已提供 `--from-env` 替代，未虚报实现。
- **CI 集成示例未在远程运行**：`examples/github-actions/commit-lint.yml` 为参考工作流，native 路径改为动态查找以适配不同平台，启用前仍需按目标平台确认。
- **UnclosedScope 诊断精度**：actual 填入未闭合片段（如 `(api`），定位指向起始 `(`，而非缺失的 `)`。
- **JSON 未使用标准库**：已评估 `@json`，但手写实现满足全部要求且零依赖，保留手写方案。
- **Footer 空行与续行**：按规范第 10 条，空行属于 footer value 的一部分，仅在下一条合法 footer 处终止；续行保留原始缩进，尾部空行丢弃。`Refs: `（空 value）视为普通 body。
- **空 scope**：`feat(): x` 按项目策略接受为 `scope = Some("")`；测试 `empty scope accepted as empty string` 严格断言该行为，不再允许 Ok / Err 双通过。规范未明确禁止该输入。

## 8. 建议提交方案

> 仅建议，未执行。请项目负责人审查后决定是否采用。

```
fix(parser): improve body and footer boundary detection
fix(parser): validate footer tokens and multiline values
fix(parser): reject misplaced breaking marker and missing colon space
fix(parser): include actual fragment in unclosed scope diagnostic
fix(json): escape control characters correctly
feat(cli): add parse lint and format commands
feat(cli): add structured output and exit codes
feat(api): add validation and footer convenience methods
feat(examples): add git hook, CI and semver examples
test: expand conformance and regression coverage
ci: add commit-lint reference workflow
docs: update usage, conformance and development log
chore: prepare module publishing metadata
```

## 9. 停止条件确认

- [x] 当前 HEAD 与开发前一致：`4403a29bc58cb1a84eafcac8dd017d6ad60941b6`
- [x] 未创建新的 Git Commit
- [x] 未进行 Git Push
- [x] 未修改远程仓库
- [x] 未改变暂存区状态（仍为空）
- [x] 所有本阶段修改均保留在本地工作区
- [x] 未发布任何软件包
- [x] 已完成真实测试与成果报告
- [x] A 目录未修改、未删除、未覆盖、未双向同步

开发操作已停止，等待项目负责人审查及下一步指令。

# moon-conventional-commit

面向 AI Agent 与 CI 的 Conventional Commits 1.0.0 结构化理解层：把一条 Git 提交信息解析为结构化数据，给出可定位的诊断，并输出可被程序消费的 JSON。

> 模块 `H-WEIL/moon-conventional-commit@0.1.1` 已发布到 [Mooncakes](https://mooncakes.io/docs/H-WEIL/moon-conventional-commit)。仓库CI要求 `moonc` 版本不低于 `1.0.0-rc3`。2026年12月27日用 `moonc v1.0.0-rc3+59b6157b9` 复测，wasm、wasm-gc、js、native在调试和发布模式下各通过106项测试。[验证命令和结果](CONFORMANCE.md) · [GitHub Actions](https://github.com/H-WEIL/moon-conventional-commit/actions/workflows/ci.yml)

> **许可与署名**：项目自身为 Apache-2.0（`LICENSE`）；`test/official_test.mbt` 引用的规范示例按 CC BY 3.0 使用，完整署名与许可正文见仓库根目录 **`THIRD_PARTY_LICENSES.md`**。

## 为什么做这个

发布工具、Git 钩子和 Agent 都需要读取提交信息。这个库把标题、正文和尾注解析为同一个 `Commit`，调用方可以读取类型、作用域和破坏性变更标记，也可以在解析失败时获取错误位置和修复建议。

以下两条消息只差一个空行。`\n`表示换行，标题下方的`Body`代表一段正文。

| 输入 | 结果 |
| --- | --- |
| `fix: x\n\nBody\nBREAKING CHANGE: test` | 最后一行仍在正文段落内，`breaking=false` |
| `fix: x\n\nBody\n\nBREAKING CHANGE: test` | 最后一行成为独立尾注，`breaking=true` |

在仓库根目录运行 `moon run cmd/main -- demo` 可查看解析和格式化示例。上述分段行为由[回归测试REPRO24](test/regression_test.mbt)验证。

## 能力

- **L0 核心解析**：header / body / footer / breaking 判定。
- **L1 结构化诊断**：错误带行号、列号、偏移、期望 token、实际片段、修复建议。
- **L2 规范一致性**：8 个规范示例测试夹具（1 例逐字引用、4 例改写、3 例自撰；含多段 body + 多 footer）+ 属性测试 + `CONFORMANCE.md`。
- **CLI 输出**。`parse --json` 成功时向标准输出写入提交对象，解析失败时向标准错误写入结构化诊断。普通 `parse`、`lint`、`format` 仍提供文本诊断。

## 快速开始

### 在自己的MoonBit项目中使用

在项目根目录添加依赖。

```bash
moon add H-WEIL/moon-conventional-commit@0.1.1
```

在调用方的 `moon.pkg` 中导入根包。如果已有 `import` 块，将这一项并入其中。

```moonbit
import {
  "H-WEIL/moon-conventional-commit" @cc,
}
```

在可执行包的 `main.mbt` 中解析消息。成功时读取作用域，失败时输出带位置和修复建议的 JSON。

```moonbit
fn main {
  match @cc.parse("feat(api): add endpoint") {
    Ok(commit) => println(commit.scope.unwrap_or("global"))
    Err(error) => println(@cc.error_to_json_string(error))
  }
}
```

### 从源码构建与测试

```bash
# 1. 安装 MoonBit 工具链后获取源码
git clone https://github.com/H-WEIL/moon-conventional-commit.git
cd moon-conventional-commit

# 2. 查看moonc版本并检查、测试和构建
moon version --all
moon check --deny-warn
moon test --deny-warn
moon build

# 3. 一键运行可运行原型（无需输入，展示解析 / 破坏性判定 / JSON / 归一化）
moon run cmd/main -- demo

# 4. 运行 CLI
moon run cmd/main -- parse --json "feat(api): add endpoint"
moon run cmd/main -- lint "fix: resolve error"
moon run cmd/main -- format "feat:  add api"

# 5. 构建 native 可执行文件
moon build --target native
# Bash下按实际生成的文件名选择程序
cli=./_build/native/debug/build/cmd/main/main
if [ -x "$cli.exe" ]; then cli="$cli.exe"; fi
"$cli" --help
```

工具链安装见 [MoonBit 官方指南](https://www.moonbitlang.com/download/)。项目使用 MoonBit 标准库，属性测试采用确定性用例集。

## 目录结构

```text
moon-conventional-commit/
├── moon.mod / moon.pkg      # 模块与根包声明（当前工具链为 moon.pkg，非 JSON）
├── *.mbt                    # 根包源码：types / diagnostic / header / body / footer / parse / json
├── cli/                     # CLI 纯逻辑包（可测试，不依赖平台 API）
├── test/*_test.mbt          # 测试：official / breaking / edge / property / expanded / regression / library_api
├── examples/                # 集成示例：git-hooks / github-actions / semver / library-usage
├── cmd/main/                # 可执行入口，moon run cmd/main
├── .github/workflows/      # 构建回归与 PR 提交检查
├── scripts/                # PR 提交检查和本地进程验证
├── LICENSE / README.md / DEVLOG.md / DEVELOPMENT.md / CONFORMANCE.md / SKILL.md
├── THIRD_PARTY_LICENSES.md / CHANGELOG.md / PUBLISH_PREP.md / POST_REGISTRATION_REPORT.md
└── .gitattributes / .gitignore
```

## API 一览

以下为面向使用者的核心 API；源码中另有诊断构造、footer 分词等 `pub` 辅助函数供扩展与测试使用，完整清单以源码为准。

```text
parse(message : String) -> Result[Commit, ParseError]
is_breaking(c : Commit) -> Bool
stringify(c : Commit) -> String
to_json_string(c : Commit) -> String        // L3
error_to_json_string(error : ParseError) -> String
is_valid(message : String) -> Bool          // 便捷校验
footers_of(c : Commit) -> Array[Footer]     // 便捷访问
breaking_description(c : Commit) -> String? // 破坏性 footer 的 value（仅 ! 标记时为 None）
ParseError::diagnostic(self) -> Diagnostic  // L1
Diagnostic::render(self) -> String          // L1
```

## CLI 命令

- `parse <message> [--json]`：解析并输出结构化结果或 JSON；`--json` 仅本子命令支持
- `lint <message>`：校验规范性，失败退出码 1
- `format <message>`：输出规范化提交文本
- `demo`：无需输入的一键可运行原型，展示解析、破坏性判定、JSON 与归一化
- `--help` / `--version`：帮助与版本
- `--from-env`：从 `MOON_CC_MESSAGE` 环境变量读取消息
  - 与位置参数同时给出时，**环境变量优先**，位置参数中的消息词被丢弃（子命令与其它选项保留）
  - 指定 `--from-env` 但环境变量未设置时，按参数错误处理（退出码 2），不报“提交信息不能为空”
  - 在 `lint` / `format` 上给出 `--json` 属参数错误（退出码 2），不会静默忽略

退出码：0 成功，1 提交信息不合规，2 参数错误或运行异常。

**输入方式**。CLI 接受位置参数或 `--from-env` 指定的环境变量。目前提供的是字符串输入，stdin 和文件读取尚未接入。

## 诊断示例

先运行 `moon build --target native`。以下命令适用于Git Bash或其他Bash环境，按实际构建产物选择文件名。

```bash
cli=./_build/native/debug/build/cmd/main/main
if [ -x "$cli.exe" ]; then cli="$cli.exe"; fi
"$cli" parse --json "feat(api: add endpoint"
"$cli" parse --json "feat(api): add endpoint"
```

第一条的退出码为 1，stderr 是单个错误对象，stdout 为空。

```json
{"error":{"type":"UnclosedScope","line":1,"column":5,"offset":4,"expected":")","actual":"(api","hint":"scope 必须用圆括号闭合，例如：feat(api): add api"}}
```

第二条的退出码为 0，stdout 是原有的提交对象，可以直接读取 `scope`，stderr 为空。

```json
{"kind":"feat","scope":"api","breaking":false,"description":"add endpoint","body":null,"footers":[]}
```

`error.type` 是解析错误枚举名。`line`、`column` 从 1 开始，`offset` 从 0 开始。坐标沿用库诊断，第 5 列指向 `(`。`expected`、`actual`、`hint` 保留原始字符串。省略消息返回文本帮助和退出码 2，显式空串返回 `EmptyMessage` 和退出码 1。调用方可以按退出码选择输出流和解码方式。

```text
输入：feat(api: x
错误：UnclosedScope
位置：第 1 行第 5 列，偏移 4（指向未闭合的 `(`）
期望：)
实际：(api
建议：scope 必须用圆括号闭合，例如：feat(api): add api
```

省略 `--json` 时，同一错误的文本诊断为 `line 1, column 5, offset 4: expected ), got (api. scope 必须用圆括号闭合，例如：feat(api): add api`。`actual` 包含从左括号到冒号前的片段 `(api`。

标题前的空白会计入原始位置。例如 `"  feat!(api): x"` 中的 `!` 位于第 7 列，偏移为 6。改成 `feat(api)!: x` 后解析成功。

## Git提交前检查

在仓库根目录执行 `moon build --target native` 后，可用 `bash scripts/test-commit-msg.sh` 直接验证[示例Hook](examples/git-hooks/commit-msg)。脚本使用临时文件，不会安装Hook。

示例过滤以 `#` 开头的注释行，保留正文和尾注。空消息交给Git处理。合法消息返回0，违规消息返回1并显示首行和定位，读不到消息文件或CLI运行异常返回2。示例默认在当前仓库的 `_build/native/debug/build/cmd/main` 下查找CLI，接入其他仓库时需调整程序路径。

## PR 提交检查

`.github/workflows/commit-lint.yml` 从 PR 事件读取 base 和 head SHA，构建 `cmd/main` 的 native 程序，再调用 `scripts/lint-pr-commits.sh`。脚本用 `git rev-list --no-merges` 选取提交，用 `%B` 读取每笔消息的标题、正文和尾注。日志按 SHA 标出结果，最后给出汇总。检查通过、消息违规、执行异常分别对应退出码 0、1、2。

本地构建后，在 Git Bash 或其他 Bash 环境运行 `bash scripts/test-lint-pr-commits.sh`，可回放本仓库前两次 PR，并在临时仓库验证拦截、跳过合并提交与执行异常。用 `python scripts/test-cli-process.py` 验证真实进程的退出码和输出流。`examples/github-actions/commit-lint.yml` 示范相同接法，依赖 `cmd/main`、`scripts/lint-pr-commits.sh` 和完整 Git 历史。

## 明确不做

- 计算 SemVer 版本或发布级别。
- 生成 changelog、执行 git 命令、读取仓库历史。
- commitlint 策略、大小写规范化、多语言语义分析。

## 规范来源与署名

本项目依据 **Conventional Commits 1.0.0** 规范实现：<https://www.conventionalcommits.org/en/v1.0.0/>

规范 Examples 章节中的提交信息示例版权归 Conventional Changelog（GitHub 组织 `conventional-commits`），按 **CC BY 3.0** 引用。
项目在 `test/official_test.mbt` 中用 8 个测试夹具验证规范一致性：其中 1 例（"多段 body + 多 footer"）
逐字取自规范原文，4 例为规范示例的改写（简化短语或追加 footer），另 3 例为项目按规范语法自撰的测试输入
（规范官网 Examples 无对应原文，亦未取自其他第三方文档）。逐例来源见 `THIRD_PARTY_LICENSES.md`。

- **第三方许可与完整署名**：见 `THIRD_PARTY_LICENSES.md`（含作者、作品名、来源 URI、改动说明与许可正文）。
- **许可 URI**：<https://creativecommons.org/licenses/by/3.0/>
- **许可正文**：<https://creativecommons.org/licenses/by/3.0/legalcode>

项目自身源码、诊断、CLI 与文档撰写不适用上述第三方许可，仍为 Apache-2.0（见 `LICENSE`）。

> 说明：Conventional Commits 官网页脚声明「License / Creative Commons - CC BY 3.0」并链接至许可 URI；
> 本项目已按该许可随源码提供完整署名与许可正文。如规范方另有声明，以其声明为准。

## 相关工作的边界

[`mizchi/bit_trailers`](https://mooncakes.io/docs/mizchi/bit_trailers) 处理尾注，
[`dijdzv/moon-release`](https://mooncakes.io/docs/dijdzv/moon-release) 和
[`unmbt/moonset`](https://mooncakes.io/docs/unmbt/moonset) 处理发布流程。
本库可单独解析一条完整消息，调用方无需访问 Git 仓库。比如，`BREAKING CHANGE:` 出现在正文段落内部时仍属正文，
出现在独立尾注段时会标记破坏性变更。标题里的 `feat!:` 也能设置该标记。版本决策由调用方负责。

## 验收自检

[规范一致性说明](CONFORMANCE.md) 列出条款、测试和解析边界。[开发说明](DEVELOPMENT.md) 记录技术取舍与 AI 协作方式。[发布检查清单](PUBLISH_PREP.md) 列出打包和安装验证步骤。

## 许可

项目代码 © 2026 H-WEIL，适用 Apache-2.0。第三方示例的署名与许可见 `THIRD_PARTY_LICENSES.md`。

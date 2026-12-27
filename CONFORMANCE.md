# CONFORMANCE：规范一致性报告

> 依据 Conventional Commits 1.0.0 规范，逐条列出规范条款、对应测试与状态。
> **0.1.1复测，2026年12月27日**。使用 `moon 0.1.20261218` 和 `moonc v1.0.0-rc3+59b6157b9` 在Windows上验证[发布源码](https://github.com/H-WEIL/moon-conventional-commit/tree/3264562c993c0685fa4ba7360115eebaab964057)。另建空白工程，从Mooncakes下载0.1.1，验证作用域、正文与尾注判定、错误JSON和带前导空格的坐标。

| 编译目标 | 调试测试 | 发布测试 | 独立工程调用 |
| --- | ---: | ---: | --- |
| wasm | 106/106 | 106/106 | 通过 |
| wasm-gc | 106/106 | 106/106 | 通过 |
| js | 106/106 | 106/106 | 通过 |
| native | 106/106 | 106/106 | 通过 |

## 规范条款与测试映射

| 规范条款 | 对应测试 |
| --- | --- |
| `feat: description` | official → feat with description |
| `fix(scope): description` | official → fix with scope |
| `type!: description` | official → feat with bang |
| `type(scope)!: description` | official → feat scope bang |
| `BREAKING CHANGE:` footer | official → BREAKING CHANGE footer |
| `BREAKING-CHANGE:` 同义词 | breaking → BREAKING-CHANGE hyphen |
| 多行 footer value | official → multi-line footer value |
| `revert: ...` | official → revert |
| 多段 body + 多 footer | official → multi-paragraph body and multiple footers |
| 空消息（空串） | edge → empty message |
| 空消息（纯空白） | edge → whitespace only |
| 缺冒号拒绝 | edge → missing colon |
| scope 未闭合拒绝 | edge → unclosed scope |
| 非法 `!` 按原始标题定位 | REPRO25，`scripts/test-cli-process.py` 对照文本和 JSON 坐标 |
| description 为空拒绝 | edge → empty description |
| 中文字符 | edge → chinese description |
| 往返一致 | property fallback: roundtrip stable |
| 正文与尾注分段 | REPRO21–REPRO24，含格式化后重新解析的断言 |
| SemVer 类型匹配忽略大小写 | semver uppercase feat、semver mixed case fix |

## 属性测试

| 性质 | 对应测试 |
| --- | --- |
| 合法 header 的 description 非空 | `test/property_test.mbt` → property fallback: valid header has non-empty description |
| breaking 当且仅当 `!` 或破坏性 footer | `test/property_test.mbt` → property fallback: breaking iff bang or breaking footer |
| parse → stringify 稳定 | `test/property_test.mbt` → property fallback: roundtrip stable |

> quickcheck 随机版已给出注释模板；依赖就绪后可启用，与确定性版并存。

## 验证命令

在完整Git克隆的根目录执行。四目标测试需要Node.js和本机C编译环境。版本检查和进程测试使用Python 3，Windows可在Git Bash中将 `python3` 替换为 `python`。

```bash
moon version --all | python3 .github/scripts/check_moonc.py
moon check --deny-warn
moon fmt --check
moon test --target all --deny-warn
moon test --target all --release --deny-warn
moon build --target native
python3 scripts/test-cli-process.py
bash scripts/test-commit-msg.sh
bash scripts/test-lint-pr-commits.sh
```

最后三条命令分别验证CLI输出流与退出码、Hook文件处理和PR提交检查，单独运行，不计入MoonBit测试数。Hook覆盖缺少参数、文件不存在、空文件、纯注释、违规消息、CRLF多行消息与形似选项的标题。

## 规范一致性与项目扩展行为

以下行为是项目实现策略，不是官方规范强制要求，记录以便区分：

- **Footer token 校验**。规范第 9 条要求以连字符替代 token 内的空白。本项目采用 ASCII 字母、数字和连字符的 token 字符集，并识别 `BREAKING CHANGE` 与 `BREAKING-CHANGE`。
- **多行 Footer 续行**：按规范第 10 条，value 仅在下一条合法 footer token/separator 处终止；空行属于 value 的一部分（可表示段落分隔），缩进与非缩进续行均支持，且保留续行原始缩进。尾部空行在遇到下一条 footer 或文本结束时丢弃，不写入 value（回归用例 REPRO17）。footer 段一旦开始，其后的非 footer 行均作为最后一条 footer 的 value 续行（footer 必须位于消息末尾，规范第 8 条）。
- **正文与 footer 分段**。正文之后的 footer 段从空行后的首个合法、非缩进 token 行开始。段落内部的 `Note: …` 和 `BREAKING CHANGE: …` 仍归正文。正文提取和 footer 解析使用同一个边界（REPRO9、REPRO23、REPRO24）。
- **stringify 段间空行**：输出时 header 与 body、body 与 footer、header 与 footer（无 body 时）之间恒以一个空行分隔，首条 footer 前补空行（规范第 8 条，对应 commitlint `footer-leading-blank`）；footer 之间用单换行。该输出是 `parse` 的固定点（回归用例 REPRO11）。
- **破坏性归一化**：`breaking` 为 true 时 `stringify` 统一在 header 输出 `!`，包括仅由 `BREAKING CHANGE` footer 标记的情况（`feat: x` + footer → `feat!: x` + footer）。语义不变，目的是让归一化结果显式携带破坏性标记。
- **header 后省略空行**。宽松模式从 header 后第一行开始处理。首行是合法 footer 时，后续内容属于 footer 段。首行是普通正文时，保留首段和后续正文段落（REPRO13、REPRO21、REPRO22）。
- **CLI 选项**：`--json` 仅 `parse` 支持，`--from-env` 三个子命令通用；在 `lint` / `format` 上给出 `--json` 按参数错误处理（退出码 2），不静默忽略；其余 `--` 开头参数按未知选项报错（退出码 2），不静默丢弃消息中的词；单参数消息内部的 `--` 词完整保留。
- **结构化诊断**。这是项目 CLI 接口。`parse --json` 对解析失败写出 `error` 对象到 stderr 并退出 1，省略消息则退出 2。覆盖见 `cli/json_diagnostic_test.mbt`、`json_wbtest.mbt` 和 `scripts/test-cli-process.py`。
- **Footer value 非空**：`Refs: ` 与 `Refs #`（空 value）按项目策略视为普通 body 文本，不生成 footer，避免无信息的空尾注。
- **破坏性 footer 分隔符**：按规范第 12 条，`BREAKING CHANGE` / `BREAKING-CHANGE` 仅接受「冒号 + 空格」；`BREAKING CHANGE #1` 这类 ` #` 形式不构成 footer，按 body 保留（回归用例 REPRO18）。
- **空 scope**：`feat(): x` 解析为 `scope = Some("")`，规范未明确禁止。
- **scope 内嵌括号**：scope 文本中再出现 `(` 或 `)` 属越界输入，按 `UnclosedScope` 拒绝（回归用例 REPRO15）。否则取首个 `)` 会截断出 `a(b` 这样的 scope，`stringify` 进而输出不合法的 `feat(a(b): x`。尾部仅保留已记录的「多重 scope」宽松形态 `feat(a)(b): x`（解析为 scope=a，`(b)` 忽略）；其他后缀（`feat(a)b: x` 等）按 REPRO16 拒绝，不再静默丢弃。
- **破坏性标记紧邻性**：`)` 与 `:` 之间只允许空串或紧邻的 `!`；`!` 前不得有空白。`feat(api)! : x`、`feat(api) !: x`、`feat(api)!x: y`、`feat(api)!!: x` 均拒绝（回归用例 REPRO16），避免 `breaking` 被静默置为 false。
- **scope 空白**：与 type 同一策略，括号内首尾空白在规范化时去除（`feat( api ): x` → `scope = "api"`，`stringify` 输出 `feat(api): x`）；括号内的内部空格保留原样（如 `api core`），不做拆分或替换（回归用例 REPRO14）。
- **type 词法**：规范要求 type 是一个名词，故 trim 后的 type 内不得含空白或括号。`feat api: x`（kind 变成 `feat api`）、`feat): x`（kind 变成 `feat)`）按 `MissingType` 拒绝，诊断给出首个越界字符的列号（回归用例 REPRO19）。type 与 scope / 冒号之间的空白仍按既有宽松策略接受（`feat (api): x` → `kind = "feat"`）；`feat/api: x` 这类无空白单 token 保持原样。
- **冒号后空格**：按规范第 1、5 条强制要求；`feat:x` 被拒绝。行尾即冒号（`feat:`）按 `EmptyDescription` 报告，因为此时缺的是 description，而不是分隔符本身。
- **description 空白**：冒号后只保留一个分隔空格，description 的首尾空白在解析时去除（`feat:  x` → `description = "x"`，`stringify` 输出 `feat: x`）；内部空格原样保留。
- **空 actual 渲染**：`Diagnostic::render` 在 `actual` 为空时输出 `(empty)` 占位，避免 `got .` 这种残缺句子；`actual` 字段本身仍为空字符串，便于程序判断。
- **破坏性标记位置**：按规范第 13 条，`!` 必须紧跟 type 或 scope 且位于冒号前；`feat!(api): x` 被拒绝。
- **大小写**：除 BREAKING CHANGE 必须大写外（规范第 15 条），type 与 token 保持原样，不做大小写归一化。

## 已知限制

- 解析器实际产生 5 类诊断（`EmptyMessage`、`MissingType`、`MissingColonSpace`、`EmptyDescription`、
  `UnclosedScope`）。`ParseError` 另含 `InvalidFooter` 变体及其构造函数 `invalid_footer_error`，
  供调用方做自定义严格校验；默认解析路径不触发，因为 footer 位置的非法 token 行按项目策略
  判为 body（见上节）。
- `UnclosedScope` 诊断的 `actual` 字段现为未闭合的 scope 片段（如 `(api`），定位指向起始 `(`，不指向缺失的 `)`；属实现精度限制。
- 诊断位置口径：`line` 与 `column` 均为 1 基，`column` 恒等于 `offset + 1`（`offset` 为 0 基字符索引）；
  五类诊断统一遵循该口径，可用 `column == offset + 1` 校验定位一致性。
- CLI 接受位置参数和 `--from-env` 环境变量输入。目前尚未接入 stdin 和文件读取。
- JSON 序列化采用手写实现而非 `@json` 标准库：实测手写转义已覆盖全部必需字符，且保持零外部依赖、四目标通过；标准库已评估但本阶段未采用。

## 规范来源

- 规范：https://www.conventionalcommits.org/en/v1.0.0/
- 署名：规范 Examples 章节示例版权归 Conventional Changelog（GitHub 组织 `conventional-commits`），按 CC BY 3.0 引用；
  官网页脚声明「License / Creative Commons - CC BY 3.0」，链接至 https://creativecommons.org/licenses/by/3.0/ 。
- 许可 URI：https://creativecommons.org/licenses/by/3.0/
- 许可正文与完整署名：见 `THIRD_PARTY_LICENSES.md`，随源码分发，满足第 4(a) 条。
- 使用位置：`test/official_test.mbt`（8 个测试：1 例逐字引用规范原文、4 例改写、3 例自撰）。
- **逐字分发范围**：仅多段 body + 多 footer 一例为规范原文逐字副本，其余 7 例不是第三方原文。
  逐例核对表见 `THIRD_PARTY_LICENSES.md` 第 1 节。

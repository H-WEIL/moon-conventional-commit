# DEVLOG：开发与设计取舍

> 本文件记录技术路径、逐轮修复与取舍，是「AI 可解释」验收条的技术底稿。
> 面向评审的完整说明（开发历程、AI 使用边界、既有工作借鉴与取舍、心得体会、已知不足）见 `DEVELOPMENT.md`。

## 目标与边界

- 目标：通过 12 月黑客松新项目方向本期验收，拿到 500 元完成支持；附带可展示的工程亮点。
- 主线：L0 解析 → L1 诊断 → L2 一致性；L3 Skill 与 L4 形式化验证为加分层。
- 边界：不做版本计算、changelog、git IO；不与 `bit_trailers`、`moon-release`、`moonset` 重合。

## 技术路径

1. **纯字符串处理**：无 FFI、无网络、无文件 IO，输入输出确定，最容易满足六条验收。
2. **两步实现**：先二维 DP 式的朴素解析（此处为逐段扫描），再做边界补强；测试向量先于实现落地。
3. **诊断与解析分离**：解析器只负责结构，诊断由 `diagnostic.mbt` 统一构造，避免位置逻辑散落。

## 关键取舍

- **为什么不用现成发布工具**：`moon-release` 等面向发布流程，未暴露独立解析 API；本库补的是可复用解析层。
- **为什么不做完整 commitlint**：策略配置与组织规范复杂度高，超出一个月可交付边界；本库只做「解析 + 诊断」，策略可由上层构建。
- **诊断为何用固定 hint 模板**：不引入模板引擎，保持零依赖；hint 覆盖高频错误即可，复杂文案可在后续迭代。
- **属性测试为何可降级**：quickcheck 需依赖与 `Arbitrary`/`Shrink` 实现；若调试受阻，用确定性用例集保证主线不被拖累，一致性报告仍成立。
- **L3 为何可裁剪**：Skill 机制属实验功能，是否按新项目方向认定未定；JSON 输出层可独立保留，取消封装不影响验收。

## 2026-12-05 的待确认事项（历史记录）

- 申报时有效 Commit 门槛：v6 按 12 笔准备；若直播确认更高，从申报后提交中前移。
- 规范署名口径：CC BY 3.0 来自第三方索引，待 12/10 直播确认（当前 12/5，尚未举行）。
  > 更正（2026-12-07）：上述「第三方索引」来源不可考，保留原记录以维持日志真实性。
  > CC BY 3.0 口径现依据组委会初审通知的认定；已按第 4(a)/(b) 条补齐署名与许可正文，
  > 见 `THIRD_PARTY_LICENSES.md`。
- Skill 认定、mooncakes.io 是否为硬门槛：待官方通知。

## 提交映射

原计划分两阶段提交。实际在 12 月 6 日将前 24 笔集中导入到 `4403a29`。后续四组修订通过 PR #1 合入。

## 后续开发阶段（2026-12-06）

> 本段由后续开发任务书驱动，记录真实开发过程、技术决策与问题修复。

### 开发基线

- HEAD：`4403a29bc58cb1a84eafcac8dd017d6ad60941b6`
- 分支：`main`，工作区与暂存区干净
- 开发前：22 个测试全部通过，四目标各 22/22
- 基线记录：`DEV_BASELINE.md`

### 复现的缺陷

以断言测试复现五个问题，全部确认存在：

1. `REPRO1`：body 中含 `: ` 的普通文本被误判为 footer（footers=3，应为 2）
2. `REPRO2`：`\b`、`\f` 未转义
3. `REPRO3`：`UnclosedScope` 的 `actual` 字段为空
4. `REPRO4`：`feat:x` 被宽松接受
5. `REPRO5`：`feat!(api): x` 被宽松接受

### 技术决策

**Footer token 校验**
- 决策：按规范第 9 条实现 token 合法性校验（仅字母数字连字符，BREAKING CHANGE 例外）
- 依据：仅靠冒号判断会把 body 中的普通句子误判为 footer；规范明确 token 用 `-` 替代空白
- 代价：含空格的 `Note: xxx` 之类文本不再视为 footer，符合规范

**多行 Footer 续行**
- 决策：value 终止依赖下一个合法 footer token/separator，而非缩进
- 依据：规范第 10 条明确终止条件
- 兼容：缩进与非缩进续行均支持

**JSON 序列化**
- 评估：core 提供 `@json` 标准库（to_json / valid / parse）
- 决策：保留手写实现
- 依据：手写转义已覆盖全部必需字符，零依赖、四目标通过；引入标准库会增加依赖且无额外收益
- 修复：`hex4` 最初用 Char 转换产生乱码，改为字符串数组查表后正确

**CLI 架构**
- 决策：拆为 `cli/` 纯逻辑包 + `cmd/main/` 平台入口
- 依据：任务书要求 CLI 与核心库分离、平台相关能力限制在 CLI 层
- 收益：CLI 逻辑可独立测试，避免 main 包黑盒测试警告

**stdin 与文件读取**
- 决策：不实现，使用 `--from-env` 环境变量输入替代
- 依据：MoonBit 同步 API 无 stdin；文件读取需 async，引入会显著增加复杂度并影响多目标兼容
- 处理：在 README、CONFORMANCE、PUBLISH_PREP 中如实记录为限制

### 修复与新增

- 修复 5 个已复现缺陷，每个配回归测试
- 新增 CLI：parse / lint / format / help / version / JSON / 退出码 / 环境变量输入
- 新增 3 个便捷 API：is_valid / footers_of / breaking_description
- 新增 3 类集成示例：Git Hook / GitHub Actions / 语义化版本建议
- 新增第三方库调用示例
- 测试从 22 增至 73

### 验证结果

- `moon check --deny-warn`：通过
- `moon fmt --check`：通过（格式化后）
- `moon test --deny-warn`：73/73
- `moon test --target all`：四目标各 73/73
- `moon build --target native`：通过，CLI 端到端验证全部路径

## 内容校验与诊断修正（2026-12-07）

按“先证伪、后修”方式追加一轮校验：10 个候选点先用实验判定，确认 2 项缺陷后修复，其余判定不成立未改动。

### 修复 1：诊断列号口径不一致

- 复现：`feat:x` 输出 `column 6, offset 4`，而 `: x`、`feat: `、空消息、`feat(api: x` 四类均为 `column = offset + 1`。
- 原因：`parse_header` 缺空格分支传入 `after_colon + 1`（即 `colon + 2`），与 `offset = colon`、`actual`（自冒号切片）不对齐。
- 修复：列号改为 `colon + 1`；`offset` 与 `actual` 不变。修复后 `feat:x` 报第 5 列、`中文:x` 报第 3 列。
- 测试：`REPRO8` 对五类错误断言 `column == offset + 1`。

### 修复 2：`--from-env` 与位置参数静默拼接

- 复现：`parse "feat: pos" --from-env --json` 且环境变量为 `feat: env` 时，退出码 0、`description` 为 `"pos feat: env"`——两条消息被拼接后当作合法输入。
- 原因：入口层把环境变量消息追加到位置参数之后，未处理输入源并存。
- 修复：新增 `cli::dispatch_with_env`，将输入源解析移入纯逻辑层：环境变量优先、丢弃位置参数中的消息词；环境变量缺失时返回退出码 2 并说明原因。`cmd/main` 只读取参数与环境变量。
- 测试：`cli/cli_test.mbt` 新增 3 条。

### 判定不成立、未改动

- emoji 与非 BMP 字符 JSON 输出：5 类输入均可被标准解析器读取，`description` 逐字一致。
- `stringify` 多行重建：多行 footer、多段 body、value 含冒号、重复 token 等 7 类往返无损。
- `parse --json`（无消息）返回 rc=1：与无参数场景 rc=2 不同，但语义可解释，未改。
- `.gitignore`、`moon.mod` 字段完整性：均符合预期。

### 换行一致性

- 逐文件字节核查发现 `DEVLOG.md`、`SKILL.md` 为 CRLF（此前一轮“全部为 LF”的表述不准确，已在校验报告第十节更正）。
- 已规范化为 LF，并验证内容等价（去 `\r` 后 SHA-256 一致、diff 统计不变）；当前全仓 CRLF 文件数为 0。

### 验证结果

- `moon check --deny-warn`、`moon fmt --check`：退出码 0
- `moon test --deny-warn`：77/77（该节实测时点数，后续轮次增至 80、83）
- `moon test --target all` 与 `--release`：四目标各 77/77
- `moon build` / `moon build --target native`：成功
- CLI 端到端 18 项断言：全部通过

## 第三轮校验：body/footer 边界与 stringify 空行（2026-12-07）

仍按“先复现、再修复”执行：用 CLI 探针逐条验证候选点，确认 2 项缺陷后修复；其余判定不成立或属既有策略，未改动。

### 修复 1：缩进行被 body 与 footers 重复收录

- 复现：`feat: x` + 空行 + `body line` + `  Refs: 123`，解析后 `body` 含 `  Refs: 123`，`footers` 同时含 `Refs`；`format` 把该行输出两次，二次解析得到 2 个 footer。
- 原因：`collect_body` 用 `is_footer_start`（排除缩进行），`parse_footers` 直接调 `parse_footer_line`（先 trim 再判定，缩进行被接受为起始行）；两处判据不一致。
- 修复：`parse_footers` 的起始行判定统一走 `is_footer_start`，缩进行只作为上一 footer 的 value 续行。
- 测试：`REPRO9`。

### 修复 2：stringify 缺 footer 前空行

- 复现：`feat: x` + 空行 + `body text` + 空行 + `Refs: 1`，`format` 输出 `body text` 后直接接 `Refs: 1`，违反规范第 8 条；无 body 时 `header` 后直接接 footer，同样缺空行。
- 原因：`stringify` 仅在 body 前补空行，footer 前统一加单个换行。
- 修复：首条 footer 前恒补空行，footer 之间保持单换行。
- 测试：`REPRO10` 与 `REPRO11`（固定点性质）。

### 判定存在但不改动

- `feat(a)(b): x` 解析为 `scope = "a"`，`(b)` 被忽略：属非法输入的宽松接受，规范未定义多重 scope，且无对应诊断变体；改动需新增错误语义，超出本轮范围。
- `feat(): x` 得 `scope = Some("")`：CONFORMANCE 已记录为规范未禁止。
- 空行之后的 `key: value` 仍收集为独立 footer：CONFORMANCE 已记录为项目策略，`stringify` 对该形态为固定点。

### 验证结果

- `moon test --deny-warn`：80/80
- `moon test --target all` 与 `--release`：四目标各 80/80

## 第四轮校验：参数边界与无空行正文（2026-12-07）

本轮换维度检查：命令行参数分词、无空行正文、footer 段后文本、模块元数据与示例文件合法性。确认 2 项缺陷后修复；元数据、YAML、hook 语法均合法，未改动。

### 修复 1：未知选项导致消息静默丢词

- 复现：`parse --json fix: support --verbose flag`（消息按词分开传入）解析为 `description = "support flag"`，`--verbose` 被丢弃，退出码仍为 0；单参数 `"fix: support --verbose flag"` 则正常。
- 原因：`dispatch` 用 `args[1:].filter(a => !a.has_prefix("--"))` 拼接消息，凡以 `--` 开头的词一律当作选项过滤，既不报错也不提示。
- 修复：改为选项白名单（`--json`、`--from-env`），其余 `--` 开头参数按未知选项报错并返回退出码 2；单参数内的 `--` 词完整保留。
- 测试：`cli/cli_test.mbt` 新增 `cli unknown option rejected`、`cli option-like word kept in single argument`。

### 修复 2：无空行正文被静默丢弃

- 复现：`feat: x` 后紧跟两行正文（无空行），解析结果为 `body = null`，正文全部消失；而同样缺空行的 `feat: x` + `Refs: 1` 却能被识别为 footer。
- 原因：`collect_body` 只在找到第一个空行后才开始收集，找不到空行即返回 `None`，与 footer 的宽松接受口径不一致。
- 修复：无空行时从首个非空行开始收集；若首个非空行本身是 footer 起始行，`body` 仍为 `None`。
- 测试：`REPRO13`。

### 判定存在但不改动

- footer 段之后的文本（如 `Refs: 1` 之后再加一段正文）不进入 `body` 也不进入 `footers`：按规范 footer 必须是最后一段，该形态本身非法；改动会改变 body 边界语义，且不影响 `stringify` 固定点性质。
- CI 仅执行默认目标测试，未跑 `--target all`：本地已实测四目标通过，属覆盖面改进而非缺陷，未改动工作流。

### 验证结果

- `moon test --deny-warn`：83/83
- `moon test --target all` 与 `--release`：四目标各 83/83
- CLI 端到端 19 项断言：全部通过

## 第五轮校验：scope 空白与测试断言一致性（2026-12-07）

本轮换维度：文档与源码交叉核对（README API 列表、CONFORMANCE 测试映射、测试名与断言）、scope 空白处理、以及此前未覆盖的 header 边界。确认 2 项后修复。

### 修复 1：scope 未做空白规范化

- 复现：`feat( api ): x` 得到 `scope = " api "`，空格进入 JSON、`stringify` 输出与下游使用方；而同一宽松策略下 `feat (api): x` 的 type 已做 trim，得到 `kind = "feat"`。
- 原因：`parse_header` 对 `kind` 调用了 `trim()`，对 scope 直接切片未规范化。
- 修复：scope 切片后同样 `trim()`；括号内部的空格保留原样（`api core` 不拆分）。
- 测试：`REPRO14`。

### 修复 2：测试名与断言相反，且弱断言无法锁定行为

- 复现：`test/expanded_test.mbt` 中 `test "empty scope rejected"` 的断言为 `Ok(c) => assert_eq(c.scope, Some(""))`，即**接受**；同时 `Err(_) => ()` 使拒绝也通过。
- 影响：测试名与 CONFORMANCE「空 scope 解析为 `Some("")`」矛盾；两种实现都能通过，回归时无法发现行为漂移。
- 修复：改名为 `empty scope accepted as empty string`，`Err` 分支改为 `fail`。
- 说明：同文件另两处 `Err(_) => ()`（REPRO4、REPRO5）与 `examples/semver/suggest_test.mbt` 一处均为「期望错误」的反向断言，写法正确，未改动。

### 交叉核对未发现问题

- README「API 一览」列出的 9 个 API 与源码 `pub fn` 全部对应；README 已注明完整清单以源码为准。
- CONFORMANCE 规范条款映射表中的 official / edge / breaking / property 测试名与实际测试名一致。
- `moon.mod` 字段、两个 YAML、`bash -n` 语法、`.gitignore` 均合法（第四轮已核，本轮复核未变）。

### 验证结果

- `moon test --deny-warn`：84/84
- `moon test --target all` 与 `--release`：四目标各 84/84
- CLI 端到端 21 项断言：全部通过

## 第六轮：参赛要求「可运行原型」专项排查（2026-12-08）

> 触发：赛事群 12-08 讨论指出，递交问卷时需提供可运行原型（几百行即可），
> 有项目因「MVP 基础可运行等要求未达到」被驳回。按三轮排查，每轮查实问题即修复。
> 本轮 84/84 为起始实测值，86/86 为三轮修复后的实测值。

### 第一轮：初审提交版本的可运行性

- 方法：用 `git archive HEAD` 把远程对应版本 `4403a29` 导出到独立目录，不混用本地改动。
- 结果：`moon check --deny-warn`、22 个测试、`moon run cmd/main` 全部通过，5 条示例均有输出且无 ERROR。
- 判定：**本项目不存在「缺少可运行原型」问题**；此前初审驳回事由为 CC BY 3.0 署名，与本次群聊所述不是同一事项。
- 查实问题：本地 CLI 化后，`moon run cmd/main` 无参数只打印帮助，评审直接运行看不到任何解析效果，
  相较初审版本的自动演示发生退化。
- 修复：新增自包含 `demo` 子命令，演示 scope、破坏性标记、多行 footer、JSON 与归一化往返；
  示例文本均为本项目自撰。README 快速开始加入一键命令。新增 2 条 CLI 测试。

### 第二轮：运行命令与示例可复现性

- 逐条实测 README 命令：`check / test / build / demo / parse / lint / format` 全部退出码 0。
- 查实问题 1：`examples/library-usage` 与 `examples/semver` 都不是 main 包，`moon run` 报 `not a main package`。
- 查实问题 2：CI 只跑 check / fmt / test / build，未验证「可运行」。
- 修复：`library-usage` 声明 `pkgtype(kind: "executable")` 并补 `main`；
  `semver` 保留库包（避免主包 blackbox 测试警告），另建 `examples/semver/cmd/main` 入口包；
  CI 增加 demo 与两条示例的实际运行验证。
- 一次失败尝试：直接把 `semver` 改为 executable 后，`moon check --deny-warn` 产生
  `Main packages will stop generating blackbox tests` 告警，已改为独立入口包，复测无告警。

### 第三轮：申报材料呈现与数字一致性

- 查实问题 1：申报书 v2 未把「可运行原型」作为可核验章节呈现，评审在问卷阶段无法直接看到入口与规模。
- 查实问题 2：本轮测试增至 86 后，多处文档仍写 84。
- 修复：申报书 v2 增加「可运行原型」小节（一键入口、非测试代码 1 088 行、演示内容、预期输出片段、CI 验证）；
  文档数量同步至 86；修正批量替换造成的 `Total tests: 86, passed: 84` 矛盾。
- 不回溯改写：本节及 `DEVELOPMENT.md` 中出现的 84/84 均为当时实测历史值，保留原样。

### 验证结果

- `moon test --deny-warn`：86/86
- `moon check --deny-warn`、`moon fmt --check`：退出码 0
- `moon run cmd/main -- demo`、`moon run examples/library-usage`、`moon run examples/semver/cmd/main`：全部退出码 0
- 全仓 CRLF 文件 0，交付文件无对话标记残留

## 第七轮排查：群聊「代码有bug」指控的三轮验证（2026-12-08）

群聊原文只提出两点：报名被驳回称「代码有bug」，以及「递交问卷时需要可运行原型」。
上一轮三轮已处理原型呈现；本轮针对第一点重新做三轮，维度为功能正确性、干净环境复现、材料与代码一致性。

### 第一轮：穷举功能探针

- 47 个定点用例覆盖合法/非法 header、scope 空白与嵌套、CRLF、多字节、控制字符、长文本、footer 续行与固定点。
- 400 个确定性模糊用例（固定随机种子）覆盖同类组合，检查退出码只允许 0/1、JSON 合法性、`format` 固定点、`lint` 与 `parse` 结论一致、诊断 `column == offset + 1`。
- 查实缺陷：`feat(a(b)): x` / `feat((a)): x` 取首个 `)` 截断 scope，得到 `scope = "a(b"`，`format` 输出 `feat(a(b): x`——一个自身不合法的 header。
- 修复：scope 文本中再出现 `(` 或 `)` 时按 `UnclosedScope` 拒绝；尾部多余括号（如 `feat(a)(b): x`）仍按既有宽松策略忽略。
- 回归：新增 `REPRO15`；测试 86 → 87。修复后 447 例探针无异常。
- 命令行钩子端到端实测：合法含 footer 消息 rc=0、非法消息 rc=1、仅注释 rc=0、缺参数 rc=2；未发现问题。

### 第二轮：干净目录从零复现

- 把当前工作区复制到无 `.git`、无 `_build` 的独立目录，按 README 逐条执行 `check / test / build / demo / parse / library-usage / semver`，七条命令退出码全为 0，实测 87/87。
- 查实问题：README 仍写「86 个测试」，与干净目录实测不符；`CHANGELOG.md` 未记录 `demo` 与两条可执行示例入口。
- 修复：README、CONFORMANCE、POST_REGISTRATION_REPORT、PUBLISH_PREP、申报书 v2 的当前值同步到 87；CHANGELOG 补 3 条 Added 与 1 条 Fixed。
- 工具链提醒：Python 的 `/tmp` 与 Git Bash 的 `/tmp` 不是同一目录，干净副本改用工作区绝对路径。

### 第三轮：材料与代码事实一致性

- 查实问题 1：申报书 v2 分项合计为 85，与总数 87 不等——CLI 测试写 15 条，实测 17 条（新增 2 条 `demo` 用例）。已改为 17 条并注明构成。
- 查实问题 2：申报书 v2 原型规模写 1 088 行，实测非测试 `.mbt` 为 1 119 行（含 `demo` 与可执行示例入口）。已更新，DEVLOG 中 1 088 行为当时的历史实测值，不回溯改写。
- 查实问题 3：CONFORMANCE 未记载 scope 内嵌括号的拒绝策略。已补入项目策略段。
- 合规结论：群聊所述「代码有bug」在本项目未发现系统性证据；本轮确认并修复 1 类真实缺陷，其余两类为文档与代码不同步。

### 验证结果

- `moon test --deny-warn`：87/87；四目标 debug 与 release 各 87/87。
- `moon check --deny-warn`、`moon fmt --check`：退出码 0。
- 447 例探针无异常；三条可运行入口与 commit-msg 钩子端到端通过。
- 仅改本地；HEAD 仍为 `4403a29`，未执行任何 git add / commit / push。

## 第八轮：五轮全量复验（2026-12-08）

要求：连续五轮，每轮都对完整内容复验，而不是把检查项拆分到不同轮次。每轮均执行 `check / fmt / test（四目标 debug+release）/ build / CLI / 示例 / 文档数字 / 许可 / 材料` 全套。

### 第一轮

- 全量基线：87/87，四目标 87/87，check/fmt 0，构建成功，CLI 与示例 rc=0。
- 查实问题：`CONFORMANCE.md` 的复验日期仍为 12-07；README、CONFORMANCE、申报书 v2 的“CI 全部命令通过”会被读成远程 CI 已验证，但远程只运行过旧版工作流（无 demo/示例步骤）。
- 修复：日期改为 2026-12-08；三处改为“按当前 CI 工作流在本地逐条执行通过”，并明确新版工作流尚未远程执行。

### 第二轮

- 全量复验：87/87，CLI 独立脚本 25 项断言全过。
- 查实问题：`POST_REGISTRATION_REPORT.md` 的 CLI 命令列表漏 `demo`，对比表写“5 子命令”；“新增未跟踪文件（19 个）”及 `cli_test 10`、`regression 7` 过期；“远程 GitHub Actions 未启用、未运行”与主 CI 已运行 1 次矛盾；空 scope 测试已改为严格接受，报告仍写“Ok 或 Err 均可”。
- 修复：补 `demo`，改为 4 子命令；未跟踪清单改为当前 11 项并更新测试数；区分主 CI（已运行旧版 1 次）与示例工作流（未启用）；空 scope 表述改为严格接受。

### 第三轮

- 全量复验：87/87，四目标与构建通过；文档引用路径检查仅命中 `*.mbt` 通配符，无缺失文件。
- 查实问题：README 的 CLI 命令列表漏 `demo`；目录树未列 `THIRD_PARTY_LICENSES.md`、`CHANGELOG.md`；CONFORMANCE 属性测试名是缩写，按精确名称检索不到。
- 修复：补 `demo` 与两份文件；属性测试名改为与源码完全一致。

### 第四轮

- 全量复验中新增 header 边界探针，查实真实缺陷：`)` 与 `:` 之间的后缀被整体丢弃。`feat(api)! : x` 得 `breaking = false`，`format` 输出 `feat(api): x`；`feat(api)!x: y` 连 `x` 一起丢弃；`feat(api) !: x` 接受非法空白；`feat(api)!!: x` 丢弃多余 `!`。
- 修复：`)` 与 `:` 之间只允许空串或紧邻的 `!`；`!` 前不得有空白；其他后缀拒绝。已记录的多重 scope 形态 `feat(a)(b): x` 保留。
- 回归：新增 `REPRO16`；测试 87 → 88。同步代码规模 1 119 → 1 184 行、缺陷类别 13 → 14、申报书分项 15 条回归、CLI 断言 25 项。
- 探针：16 个合法形态全部接受且为固定点，13 个非法形态全部拒绝，诊断 `column == offset + 1`。

### 第五轮

- 全量复验：88/88，四目标 debug/release 各 88/88，check/fmt 0，构建成功，CLI 25 项与 header 29 例探针全过。
- 查实问题：`DEV_BASELINE.md` 自述“仅作开发记录，不提交”，README 目录树却把它列为项目文件；临时校验脚本排除说明只列了两个脚本。
- 修复：从 README 目录树移除 `DEV_BASELINE.md`；排除说明改为覆盖全部临时脚本。
- 最终一致性：申报书分项合计 88；当前文档无 87/1 119/十三类等旧值；CRLF 0；无对话标记残留。

### 验证结果

- `moon test --deny-warn`：88/88；四目标 debug 与 release 各 88/88。
- `moon check --deny-warn`、`moon fmt --check`：退出码 0。
- CLI 独立断言 25 项、header 形态探针 29 例：全部通过。
- 仅改本地；HEAD 仍为 `4403a29`，未执行任何 git add / commit / push。

## 第九轮：再五轮全量复验（2026-12-08）

要求：连续五轮，每轮都对完整内容复验（`check / fmt / test 四目标 debug+release / build / CLI / 示例 / 文档数字 / 许可 / 材料`），当轮发现的问题当轮修复，不把检查项拆分到不同轮次。起始基线 88/88，结束 90/90。

### 第一轮

- 全量基线：88/88，四目标 88/88，check/fmt 0，构建成功，demo 与两条示例 rc=0。
- 查实缺陷：footer 段后隔一个空行的文本被静默丢弃。`feat: x\n\nRefs: 1\n\ntrailing paragraph` 经 `format` 只剩 `feat: x\n\nRefs: 1`；续行缩进也被 `trim` 抹掉。
- 原因：`parse_footers` 把空行当作 footer 段终止符并 flush，后续非 footer 行因 `current = None` 被丢弃；`collect_body` 已在前一条 footer 处停止，该段既不进 body 也不进 footers。
- 依据：规范第 10 条明确 footer value 可含换行，仅在下一条合法 footer token/separator 处终止；空行不属于终止条件。
- 修复：空行先挂起，遇到续行时按数量补回；续行保留原始缩进；尾部空行在遇到下一条 footer 或结束时丢弃。
- 回归：新增 `REPRO17`；测试 88 → 89。

### 第二轮

- 全量复验：89/89，四目标 debug/release 各 89/89。
- 查实问题：规范条款编号引用有两处系统性错误——body 前空行应为第 6 条（原写第 7 条），footer 前空行应为第 8 条（原写第 7 条）；涉及 `body.mbt`、`parse.mbt`、`CONFORMANCE.md`（2 处）、`CHANGELOG.md`、`test/regression_test.mbt` 注释、`DEVLOG.md` 记录。
- 核对：对照规范 1.0.0 原文逐条复核全部「第 N 条」引用；#1/#5 冒号空格、#8 footer 结构、#9 token、#10 value、#12 破坏性 footer、#13 `!`、#15 大写、#16 同义词均正确。
- 同步修正：README 与申报书的「官方 8 类示例」改为「8 个规范示例测试夹具（1 例逐字引用、4 例改写、3 例自撰）」；署名改动说明补「追加 footer」；`PUBLISH_PREP.md` 生成物检查项改为待清理并说明已被 `.gitignore` 排除；申报书补「阶段四」并同步 89/89。

### 第三轮

- 全量复验：89/89；机器核对文档数字、`REPRO` 编号与文件引用。
- 查实问题：`REPRO16` 拒绝用例写「5 个」实为 6 个；`DEVLOG.md` 中测试文件路径缺 `cli/` 前缀；`DEVELOPMENT.md` 回归范围仍写 `REPRO1`–`REPRO14` / 13 条、非测试代码 1 020 行、缺陷分类「十一类产品 + 一类测试」与总数 14 不符；`POST_REGISTRATION_REPORT.md` 空 scope 条目重复、根包 `pub fn` 写 25（实测 26）、「已清理生成物」与本地实际不符；申报书残留 1 020 行与 88/88。
- 修复：全部同步为当前实测值；`DEVELOPMENT.md` 改为 1 184 行、17 条回归、十六类问题；申报书改为 90/90 与 1 184 行；`POST` 合并重复条目并改写生成物说明。
- 复核：文档引用的仓库文件全部存在；当前值 90 无残留旧值。

### 第四轮

- 全量复验：89/89，四目标 debug/release 各 89/89。
- 查实缺陷 1：`BREAKING CHANGE #1` / `BREAKING-CHANGE #9` 被判定为破坏性 footer（`breaking = true`），违反规范第 12 条「BREAKING CHANGE 后必须是冒号、空格与 description」。
- 查实缺陷 2：`Refs #` 生成空 value footer，与 `Refs: ` 视为 body 的既有策略不一致。
- 修复：`find_footer_separator` 对 `BREAKING CHANGE` / `BREAKING-CHANGE` 仅接受 `: `；`parse_footer_line` 拒绝空 value，按 body 保留。
- 回归：新增 `REPRO18`；测试 89 → 90；缺陷类别 14 → 16，回归用例 15 → 17。
- 文档：`CONFORMANCE.md` 补「破坏性 footer 分隔符」「Footer value 非空」「stringify 破坏性归一化」三条策略；`CHANGELOG.md` 补对应 Fixed 条目；全仓当前测试数同步为 90。

### 第五轮

- 全量复验：90/90，四目标 debug/release 各 90/90，check/fmt 0，wasm 与 native 构建成功，demo 与两条示例 rc=0，CLI 25 项断言全过。
- 查实问题：本轮编辑引入 6 份文档 CRLF（`README.md`、`CONFORMANCE.md`、`CHANGELOG.md`、`DEVELOPMENT.md`、`POST_REGISTRATION_REPORT.md`、`PUBLISH_PREP.md`），与 `.gitattributes` 的 `eol=lf` 及「全仓 CRLF 0」声明不符。
- 修复：逐文件字节级归一为 LF，复核 0；同时确认无 BOM、无行尾空白；`bash -n examples/git-hooks/commit-msg` 通过。
- 最终核对：`moon test --deny-warn` 90/90；四目标 debug/release 各 90/90；`moon check --deny-warn`、`moon fmt --check` 退出码 0；`moon build` 与 `moon build --target native` 成功；CLI 独立断言 25/25；文档当前值、`REPRO` 编号、文件引用机器核对无偏差；工作区 29 项变更（18 修改 + 11 未跟踪）。

### 第六轮

- 全量复验：90/90，四目标 debug/release 各 90/90，check/fmt 0，native 构建成功。
- 查实缺陷 1：`lint --json` / `format --json` 被接受但无效果——输出仍是 `OK` / 纯文本，退出码 0。与「未知选项不得静默忽略」的既定原则矛盾，调用方会误以为拿到 JSON。修复：`--json` 仅 `parse` 接受，其余子命令按参数错误退出码 2。
- 查实缺陷 2：`moon-cc --from-env`（无子命令）把选项当成子命令，报 `unknown command '--from-env'`；修复为 `error: missing command`。
- 验证：CLI 端到端复测 `lint/format --json` 均 rc=2；`parse --json` 仍 rc=0；`--from-env` 单独运行 rc=2 且提示正确。
- 回归：`cli/cli_test.mbt` 新增 2 条测试，测试 90 → 92。

### 第七轮

- 全量复验：92/92，四目标 debug/release 各 92/92，check/fmt 0，wasm 与 native 构建成功，demo 与两条示例 rc=0。
- 查实缺陷：`examples/github-actions/commit-lint.yml` 的 `git rev-list origin/<base>..HEAD` 未排除 merge commit。`pull_request` 事件检出的是 `refs/pull/N/merge`，HEAD 即一个 "Merge ..." 提交，按 Conventional Commits 必然判为不合规——示例一旦启用，每个 PR 都会失败。
- 本地复现：临时仓库构造 `--no-ff` 合并后，`rev-list BASE..HEAD` 含 "Merge branch 'feature'"，`rev-list --no-merges` 只剩真实提交；确认判据成立后修复。
- 修复：命令改为 `git rev-list --no-merges ...`；同时把 `git log --format=%s` 改为 `%B`，按「校验提交信息」语义传完整消息（当前 lint 只对 header 报错，此改动不改变现有判定，但避免示例被复用、扩展 footer 校验时只看到主题）。
- 查实缺陷 2：type 词法未校验。`feat api: x` 得到 `kind = "feat api"`、`feat): x` 得到 `kind = "feat)"`，`lint` 均返回 0。规范要求 type 是一个名词，空白与孤立括号已越过 header 语法。
- 修复：trim 后的 type 内出现空白或括号时按 `MissingType` 拒绝，并给出首个越界字符的列号/偏移；`feat (api): x`（type 与 scope 之间空白）等既有宽松边界保持不变。
- 回归：新增 `REPRO19`；测试 92 → 93；`CONFORMANCE.md` 补「type 词法」策略，`CHANGELOG.md` 补对应 Fixed 条目。
- 复核：YAML 可被 `yaml.safe_load` 解析；改动仅限示例工作流、`header.mbt`、`diagnostic.mbt`、回归测试与文档。

### 第八轮

- 全量复验：93/93，四目标 debug/release 各 93/93，check/fmt 0，构建成功，示例 rc=0。
- 查实缺陷 1：`actual` 为空时 `Diagnostic::render` 输出 `got .`（两个空格夹句点）。空消息（`lint ""`）与 `: x` 都会命中，诊断句子残缺。修复：渲染时用 `(empty)` 占位，`actual` 字段仍保持空串。
- 查实缺陷 2：`feat:`（行尾即冒号）被报为 `MissingColonSpace`，提示「必须使用冒号加空格」，但实际缺的是 description。修复：冒号位于行尾时改报 `EmptyDescription`；`feat:x` 仍报缺空格。
- 查实缺陷 3：`demo --bogus` / `demo --json` 静默返回演示结果，退出码 0，与选项白名单规则不一致。修复：demo 拒绝任何参数或选项，退出码 2。
- 回归：新增 `REPRO20` 与 `cli demo rejects extra args`；测试 93 → 95；`CONFORMANCE.md` 补 description 空白与空 actual 渲染策略。
- 复核：`lint ""` 输出 `got (empty)`；`parse "feat:"` 输出 `expected description, got (empty)`；`demo --bogus` rc=2，`demo` rc=0。

### 第九轮

- 全量复验：95/95，四目标 debug/release 各 95/95，check/fmt 0，构建与示例 rc=0，37 项 CLI 断言全过，700 例随机差分测试 0 问题。
- 查实问题：`CONFORMANCE.md` 的「条款 → 测试」映射有两处引用错误——`edge → empty / whitespace only` 实际是两条独立测试；`edge → roundtrip` 的实际测试名是 `roundtrip: parse then stringify`，类别也不是 `edge`。按表检索会找不到对应用例。
- 修复：空消息拆成「空串」「纯空白」两行并分别指向 `edge: empty message`、`edge: whitespace only`；往返行改指 `roundtrip: parse then stringify`。
- 复核：脚本提取表中全部 `类别 → 测试名` 映射，与 95 条测试名逐一比对，缺失 0。
- 说明：本轮未改代码，测试数保持 95。

### 第十轮

- 全量复验：95/95，四目标 debug/release 各 95/95，check/fmt 0，wasm 与 native 构建成功，demo 与两条示例 rc=0。
- 复验探针：37 项 CLI 端到端断言全过；700 例随机差分测试 0 问题（幂等、结构往返、退出码、JSON、诊断列号）；`CONFORMANCE` 表格 17 条映射与 95 条测试名逐一比对，缺失 0。
- 查实问题 1：申报书仍写「CLI 端到端断言 34 项」，本轮实际脚本为 37 项（第八轮新增 3 项后未同步）。
- 查实问题 2：「十七类缺陷」这一计数无法从仓库材料复现（报告只有 10 个根因小节、19 条回归用例），属不可验证声明。按项目「不虚报」原则，`POST_REGISTRATION_REPORT.md` 与 `DEVELOPMENT.md` 改为可核对的表述：「已修复缺陷均有回归用例（`REPRO1`–`REPRO20`）」。
- 修复：申报书 34 → 37；两处类别计数改为回归用例计数。
- 最终核对：非测试代码 1 248 行；测试 95；回归 19 条（`REPRO1`–`REPRO20`，缺 `REPRO12`）；CLI 测试 20 条；CLI 断言 37 项。

### 验证结果

- `moon test --deny-warn`：95/95；四目标 debug 与 release 各 95/95。
- `moon check --deny-warn`、`moon fmt --check`：退出码 0；`moon build` 与 `moon build --target native` 成功。
- CLI 独立断言 37 项：全部通过；demo 与 `examples/library-usage`、`examples/semver/cmd/main` 均 rc=0；700 例随机差分 0 问题。
- 全仓 CRLF 0、BOM 0、行尾空白 0；缺陷回归 `REPRO1`–`REPRO20`（缺 `REPRO12`），共 19 条。
- 非测试代码 1 248 行；工作区 30 项变更（19 修改 + 11 未跟踪）；仅改本地，HEAD 仍为 `4403a29`，未执行任何 git add / commit / push。


## 2026-12-10 参赛审查修订

- 正文和尾注共用一个段落边界。REPRO21–REPRO24 覆盖正文丢失、尾注续行重复、段落内标签和破坏性误判，并验证格式化后重新解析的结果。
- SemVer 示例按大小写不敏感的方式匹配类型。GitHub Actions 示例指向上游 `releases/v1`。CLI demo 展示带续行的尾注值。
- 候选版 `check`、`fmt --check`、构建、CLI 和两条可执行示例通过。四目标 debug 与 release 各通过 101 项。候选版 GitHub Actions 运行待在公开提交上核验。

## 2026-12-14 公开版复核与示例修正

- [PR #1](https://github.com/H-WEIL/moon-conventional-commit/pull/1) 已于 12 月 11 日合入 `71ed02b`。[同一提交的 CI](https://github.com/H-WEIL/moon-conventional-commit/actions/runs/48603871145) 通过。从该提交重新检出后，四个目标的 debug 和 release 各通过 101 项测试。
- 用 `lint "fix:no space"` 分别调用两个名为 `main` 的构建产物，CLI 返回 1，SemVer 示例返回 0。修订后的工作流示例指定 `cmd/main` 产物，并按 PR 事件记录的两个提交 SHA 读取范围。示例仍在 `examples/` 下。
- 在隔离副本用 Git Bash 运行示例中的校验步骤。PR #1 的四笔提交全部通过。临时构造的 `fix:missing space` 被拦截，诊断指向第 1 行第 4 列。无效提交范围使步骤失败。临时测试对象仅存在于隔离副本中。
- 新项目验收按[赛事章程第 5.1 节](https://bxup9uklfcb.feishu.cn/wiki/Dx4Bwd6D1i3GfHkajQCcF7SznEd)准备 mooncakes.io 发布。打包和安装复核见 `PUBLISH_PREP.md`。

## 2026-12-14 初审后离线开发

- 基线 `7b92a55` 的 `parse --json` 成功时输出提交对象，解析失败时输出文本。本轮复用 `Diagnostic` 和字符串转义实现 `error` 对象。失败保留 stderr 和退出码 1，成功接口保持兼容。省略参数退出 2，显式空串归入 `EmptyMessage`。环境变量中的消息直接作为解析数据。
- 仓库工作流从事件记录的 base 和 head SHA 枚举非合并提交。每笔读取完整消息，分别汇总通过、违规和执行异常。脚本明确选择 `cmd/main` 产物，本地回放使用同一脚本。
- 从申报基线单独构建后复核正文与尾注用例，确认位置变化会改变 `breaking`。旧构建产物曾给出不同结果。复测前先构建当前代码。
- 四个目标在 debug 和 release 下各通过 105 项测试。两个既有 PR 的本地历史分别通过 4 笔和 2 笔，临时仓库同时验证多笔违规、合并跳过、完整消息和执行失败。远端结果按后续真实 PR 的提交与运行记录核验。

## 2026-12-15至19日 公开验证与首次发布

- [PR #3](https://github.com/H-WEIL/moon-conventional-commit/pull/3)的两笔提交通过逐笔检查。[PR #4](https://github.com/H-WEIL/moon-conventional-commit/pull/4)用 `fix:no space` 触发预期失败，关闭后未合入。
- [PR #5](https://github.com/H-WEIL/moon-conventional-commit/pull/5)合入 `c6263a2` 后发布0.1.0。独立项目从Mooncakes安装，核对包内48个文件和对应源码。

## 2026-12-22 诊断坐标和Hook异常处理

- [#6](https://github.com/H-WEIL/moon-conventional-commit/issues/6) 在标题前加两个空格，旧版仍给出偏移4。先用REPRO25和进程测试复现，再用类型裁剪前后的长度差还原原始位置。修复后偏移6，第7列。文本和JSON结果一致。
- [#7](https://github.com/H-WEIL/moon-conventional-commit/issues/7) 过滤管道曾忽略文件读取失败。改用sed过滤注释，保留读取失败状态。现在不存在的文件返回2，可读的空文件和纯注释文件返回0。标题通过环境变量传入，避免被当作CLI选项。
- native CLI和Hook测试加入CI。0.1.1本地候选版四目标的调试和发布模式各通过106项测试。AI参与复现、实现、测试、文档整理和发布检查。
- [PR #8的首次CI](https://github.com/H-WEIL/moon-conventional-commit/actions/runs/51010065030)在Linux上通过了106项测试，但新增的进程测试假定可执行文件名为 `main`，因找不到文件而中止。改为在 `cmd/main` 构建目录中检查 `main.exe` 和 `main`，并同步更新调用示例。

## 2026-12-27 编译器版本与跨目标复测

- 12月22日发布0.1.1时，本地验证使用rc1，[主分支CI](https://github.com/H-WEIL/moon-conventional-commit/actions/runs/51010701294)使用rc2。为核对新的编译器要求，重新检出 `3264562`，使用独立安装的 `moonc v1.0.0-rc3+59b6157b9` 复测。
- 四个目标在调试与发布模式下各通过106项测试。CLI、Hook、PR提交检查回放和三个示例均通过。新工程从Mooncakes下载0.1.1，四目标调用通过，安装的49个文件与原发布包逐字节相同。
- 两个工作流读取 `moon version --all` 的 `moonc` 行，低于1.0.0-rc3或无法识别版本时停止。常规CI运行四目标调试及发布测试。此次只变更CI和文档，保留0.1.1发布内容。

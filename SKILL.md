# SKILL：moon-conventional-commit

> L3 加分层，可裁剪。未完成本文件不影响六条验收；取消时请从 README 删除对应宣称。

## 用途

给定一个 Git 提交信息，输出结构化 JSON 与诊断建议，供 AI Agent 或 CI 在提交前自检。

## 调用方式

目标形态（以实测为准）：

```bash
moon runwasm <包名>@<版本>
```

- 包发布需 wasm target：`moon.mod` 当前已设 `preferred_target = "wasm"`；`supported_targets` 未显式设置（本仓库四目标均可构建与测试）。
- mooncakes.io 发布后自动构建 `.wasm`，供 `moon runwasm` 调用。
- **本形态未实测**：`moon runwasm` 调用尚未成功执行，故本文件仅作为加分层说明，不宣称已可用。

## 输入与输出

通过 native CLI 的 `parse --json <message>` 传入一行或多行消息。也可以加 `--from-env` 从 `MOON_CC_MESSAGE` 读取。

| 退出码 | 读取方式 |
| --- | --- |
| 0 | 从 stdout 读取提交对象。字段为 `kind`、`scope`、`breaking`、`description`、`body`、`footers` |
| 1 | 从 stderr 读取 `error` 对象。字段为 `type`、`line`、`column`、`offset`、`expected`、`actual`、`hint` |
| 2 | 从 stderr 读取参数错误及用法文本 |

库调用可用 `ParseError::diagnostic()` 读取诊断，用 `error_to_json_string` 序列化错误。

## 示例

```text
输入：feat(api: x
输出：UnclosedScope，第 1 行第 5 列，偏移 4，期望 )，实际片段为 "(api"，建议补为 feat(api): x
```

## 实测清单

- [x] wasm target 构建通过（本地实测）
- [ ] `moon runwasm` 调用成功
- [x] JSON 输出可被标准解析器解析（本地实测）
- [ ] 12/10 直播确认 Skill 形态的新项目方向认定
- [ ] 12/18 决策点：未跑通则取消封装，保留 JSON 输出层

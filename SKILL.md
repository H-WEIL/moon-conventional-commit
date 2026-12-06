# SKILL：moon-conventional-commit

> L3 加分层，可裁剪。未完成本文件不影响六条验收；取消时请从 README 删除对应宣称。

## 用途

给定一个 Git 提交信息，输出结构化 JSON 与诊断建议，供 AI Agent 或 CI 在提交前自检。

## 调用方式

目标形态（以实测为准）：

```bash
moon runwasm <包名>@<版本>
```

- 包发布需 wasm target：`moon.mod` 中设置 `supported_targets = ["wasm"]`、`preferred_target = "wasm"`。
- mooncakes.io 发布后自动构建 `.wasm`，供 `moon runwasm` 调用。

## 输入 / 输出

- 输入：一行或多行提交信息字符串。
- 输出：`kind`、`scope`、`breaking`、`description`、`footers`、`diagnostics` 的 JSON。
- 错误：输出结构化诊断（行、列、偏移、期望、实际、建议），不 panic。

## 示例

```text
输入：feat(api: x
输出：UnclosedScope，第 1 行第 10 列，期望 )，建议补为 feat(api): x
```

## 实测清单

- [ ] wasm target 构建通过
- [ ] `moon runwasm` 调用成功
- [ ] JSON 输出可被下游解析
- [ ] 12/10 直播确认 Skill 形态的新项目方向认定
- [ ] 12/18 决策点：未跑通则取消封装，保留 JSON 输出层

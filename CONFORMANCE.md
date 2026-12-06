# CONFORMANCE：规范一致性报告

> 依据 Conventional Commits 1.0.0 规范，逐条列出规范条款、对应测试与状态。
> **验证状态：22/22 测试通过**（MoonBit `moon 0.1.20261126` / `moonc v1.0.0-rc1`，2026-12-06 本地实测）。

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
| 空消息拒绝 | edge → empty / whitespace only |
| 缺冒号拒绝 | edge → missing colon |
| scope 未闭合拒绝 | edge → unclosed scope |
| description 为空拒绝 | edge → empty description |
| 中文字符 | edge → chinese description |
| 往返一致 | edge → roundtrip |

## 属性测试

| 性质 | 对应测试 |
| --- | --- |
| 合法 header 的 description 非空 | `property_test.mbt` → property fallback: valid header |
| breaking 当且仅当 `!` 或破坏性 footer | `property_test.mbt` → property fallback: breaking iff |
| parse → stringify 稳定 | `property_test.mbt` → property fallback: roundtrip |

> quickcheck 随机版已给出注释模板；依赖就绪后可启用，与确定性版并存。

## 验证命令

```bash
moon check --deny-warn
moon test --deny-warn
moon build
```

实测结果：CI 全部命令通过；`moon test --deny-warn` 输出 `Total tests: 22, passed: 22, failed: 0`。`moon test --target all` 与 `moon test --target all --release` 在 wasm / wasm-gc / js / native 四目标各 22/22 通过。命令输出可作为验收材料附件。

## 规范来源

- 规范：https://www.conventionalcommits.org/en/v1.0.0/
- 署名：规范文本版权归 conventional-changelog 项目，CC BY 3.0 引用。

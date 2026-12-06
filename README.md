# moon-conventional-commit

面向 AI Agent 与 CI 的 Conventional Commits 1.0.0 结构化理解层：把一条 Git 提交信息解析为结构化数据，给出可定位的诊断，并输出可被程序消费的 JSON。

> 状态：开发中。本 README 为骨架，后续提交将补全 API、规范署名与验收说明。

## Scope

- L0 核心解析：header / body / footer / breaking 判定。
- L1 结构化诊断：行号、列号、偏移、期望 token、实际片段、修复建议。
- L2 规范一致性：官方示例 + 属性测试 + CONFORMANCE 报告。
- L3 Agent-ready（可裁剪）：JSON 输出；Skill 封装为加分层。

## 明确不做

- 不计算 SemVer 版本、不生成 changelog、不执行 git 命令。
- 不做 commitlint 策略、大小写规范化与多语言语义分析。

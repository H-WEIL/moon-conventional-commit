# Agent调用指南

使用native CLI读取单条提交消息。解析成功后读取提交对象，失败后按原始标题的位置与修复建议处理，再次解析确认结果。

## 从仓库根目录运行

以下命令使用Bash。在Windows的Git Bash下选择同一目录中的 `main.exe`。

```bash
moon build --target native
cli=./_build/native/debug/build/cmd/main/main
if [ -x "$cli.exe" ]; then cli="$cli.exe"; fi
"$cli" parse --json "feat(api): add endpoint"
```

多行消息或以 `--` 开头的消息可用环境变量传入。

```bash
MOON_CC_MESSAGE=$'fix: x\n\nBody\n\nBREAKING CHANGE: test' "$cli" parse --json --from-env
```

## 输出约定

| 退出码 | 含义 | 读取方式 |
| --- | --- | --- |
| 0 | 解析成功 | 从 stdout 读取 `kind`、`scope`、`breaking`、`description`、`body` 和 `footers` |
| 1 | 消息不合法 | 从 stderr 读取 `error` 的 `type`、`line`、`column`、`offset`、`expected`、`actual` 和 `hint` |
| 2 | 参数或调用错误 | 读取 stderr 的文本说明，检查参数和环境变量 |

`feat(api: add endpoint` 缺少右括号。错误类型为 `UnclosedScope`，第1行第5列指向左括号。在 `api` 后补上 `)` 再运行，退出码为0，`scope` 为 `api`。`line` 和 `column` 从1开始，`offset` 从0开始。前导空白计入原始坐标。

库调用可用 `ParseError::diagnostic()` 读取诊断，用 `error_to_json_string` 序列化错误。`python3 scripts/test-cli-process.py` 复测真实CLI的输出流和退出码。

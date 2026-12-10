///|
// CLI 逻辑层自动化测试：命令分发、输出与退出码。

test "cli help" {
  let r = @cli.dispatch(["--help"])
  assert_eq(r.is_error, false)
  assert_eq(r.exit_code, 0)
  assert_eq(r.output.contains("USAGE"), true)
}

///|
test "cli version" {
  let r = @cli.dispatch(["--version"])
  assert_eq(r.output.contains("0.1.0"), true)
  assert_eq(r.exit_code, 0)
}

///|
test "cli parse human" {
  let r = @cli.dispatch(["parse", "feat(api): add endpoint"])
  assert_eq(r.exit_code, 0)
  assert_eq(r.output.contains("kind: feat"), true)
  assert_eq(r.output.contains("scope: api"), true)
}

///|
test "cli parse json" {
  let r = @cli.dispatch(["parse", "feat(api): add endpoint", "--json"])
  assert_eq(r.exit_code, 0)
  assert_eq(r.output.contains("\"kind\":\"feat\""), true)
}

///|
test "cli lint valid" {
  let r = @cli.dispatch(["lint", "fix: resolve parsing error"])
  assert_eq(r.is_error, false)
  assert_eq(r.exit_code, 0)
  assert_eq(r.output, "OK")
}

///|
test "cli lint invalid" {
  let r = @cli.dispatch(["lint", "bad message"])
  assert_eq(r.is_error, true)
  assert_eq(r.exit_code, 1)
  assert_eq(r.output.contains("expected"), true)
}

///|
test "cli format" {
  let r = @cli.dispatch(["format", "feat:  add api"])
  assert_eq(r.exit_code, 0)
  assert_eq(r.output, "feat: add api")
}

///|
test "cli no args" {
  let r = @cli.dispatch([])
  assert_eq(r.is_error, true)
  assert_eq(r.exit_code, 2)
}

///|
test "cli unknown command" {
  let r = @cli.dispatch(["bogus"])
  assert_eq(r.is_error, true)
  assert_eq(r.exit_code, 2)
}

///|
test "cli missing message" {
  let r = @cli.dispatch(["parse"])
  assert_eq(r.exit_code, 2)
}

///|
// 输入源互斥：--from-env 与位置参数同时给出时，环境变量优先，位置参数中的消息词被丢弃。
// 修复前两条消息会被空格拼接成 "feat: positional feat: from env" 并静默返回错误解析结果。
test "cli from-env overrides positional message" {
  let r = @cli.dispatch_with_env(
    ["parse", "feat: positional", "--from-env", "--json"],
    Some("feat: from env"),
  )
  assert_eq(r.exit_code, 0)
  assert_eq(r.output.contains("\"description\":\"from env\""), true)
  assert_eq(r.output.contains("positional"), false)
}

///|
// --from-env 但环境变量缺失：应按参数错误处理，而不是报“提交信息不能为空”。
test "cli from-env without env var" {
  let r = @cli.dispatch_with_env(["lint", "--from-env"], None)
  assert_eq(r.is_error, true)
  assert_eq(r.exit_code, 2)
  assert_eq(r.output.contains("MOON_CC_MESSAGE"), true)
}

///|
// 未指定 --from-env 时，环境变量应被忽略，行为与 dispatch 一致。
test "cli env ignored without flag" {
  let r = @cli.dispatch_with_env(["lint", "fix: ok"], Some("bad message"))
  assert_eq(r.exit_code, 0)
  assert_eq(r.output, "OK")
}

///|
// 第四轮校验回归：消息被分词后含 "--" 开头的词时，原实现一律过滤，导致静默丢词——
// `lint fix: support --verbose flag` 被解析为 `fix: support flag` 且退出码 0。
// 修复后未知选项按参数错误处理；--json / --from-env 两个已知选项行为不变。
test "cli unknown option rejected" {
  let r = @cli.dispatch(["parse", "fix:", "support", "--verbose", "flag"])
  assert_eq(r.is_error, true)
  assert_eq(r.exit_code, 2)
  assert_eq(r.output.contains("unknown option '--verbose'"), true)
}

///|
// 单参数传入时，消息内部的 "--" 词不是选项，必须完整保留（不被过滤）。
test "cli option-like word kept in single argument" {
  let r = @cli.dispatch(["format", "feat: add --json output"])
  assert_eq(r.exit_code, 0)
  assert_eq(r.output, "feat: add --json output")
}

///|
// 第五轮校验回归：--json 只对 parse 有意义。原实现在 lint / format 上也接受该选项，
// 却仍输出 "OK" / 纯文本，退出码 0，调用方会误以为拿到了 JSON。
test "cli json rejected outside parse" {
  let lint = @cli.dispatch(["lint", "fix: ok", "--json"])
  assert_eq(lint.is_error, true)
  assert_eq(lint.exit_code, 2)
  assert_eq(lint.output.contains("only valid for parse"), true)

  let fmt = @cli.dispatch(["format", "feat: x", "--json"])
  assert_eq(fmt.is_error, true)
  assert_eq(fmt.exit_code, 2)

  let parse = @cli.dispatch(["parse", "feat: x", "--json"])
  assert_eq(parse.exit_code, 0)
  assert_eq(parse.output.contains("\"kind\":\"feat\""), true)
}

///|
// --from-env 是选项而不是子命令：单独给出时应报缺少命令，而不是
// "unknown command '--from-env'"。
test "cli from-env alone reports missing command" {
  let r = @cli.dispatch_with_env(["--from-env"], Some("feat: x"))
  assert_eq(r.is_error, true)
  assert_eq(r.exit_code, 2)
  assert_eq(r.output.contains("missing command"), true)
  assert_eq(r.output.contains("unknown command"), false)
}

///|
// 第一轮参赛要求排查：本地 CLI 把无参数运行改为帮助文本后，评审直接运行
// `moon run cmd/main` 看不到任何解析效果，相较初审版本的可运行原型发生了退化。
// 新增自包含 demo 子命令，锁定「无需输入即可展示解析、破坏性判定与 footer」的行为。
test "cli demo is self-contained" {
  let r = @cli.dispatch(["demo"])
  assert_eq(r.is_error, false)
  assert_eq(r.exit_code, 0)
  assert_eq(r.output.contains("runnable prototype"), true)
  assert_eq(r.output.contains("INPUT : feat(api): add endpoint"), true)
  assert_eq(r.output.contains("BREAK : true"), true)
}

///|
// demo 的三条用例分别覆盖 scope、破坏性标记与多行 footer，且 JSON 为合法结构片段。
test "cli demo covers parse json and footer" {
  let r = @cli.dispatch(["demo"])
  assert_eq(r.output.contains("KIND  : feat"), true)
  assert_eq(r.output.contains("\"breaking\":true"), true)
  assert_eq(
    r.output.contains("ROUND : feat(api)!: replace legacy endpoint"),
    true,
  )
  assert_eq(
    r.output.contains(
      "\"value\":\"drop legacy interface\\nMigrate callers before upgrading.\"",
    ),
    true,
  )
  assert_eq(
    r.output.contains(
      "ROUND : fix!: handle empty payload\n\nBREAKING CHANGE: drop legacy interface\nMigrate callers before upgrading.",
    ),
    true,
  )
}

///|
// demo 不接受参数或选项：旧实现 `demo --bogus` 静默返回演示结果，退出码 0。
test "cli demo rejects extra args" {
  let r = @cli.dispatch(["demo", "--bogus"])
  assert_eq(r.is_error, true)
  assert_eq(r.exit_code, 2)
  assert_eq(r.output.contains("does not accept"), true)
}

///|
// CLI 逻辑层：命令分发、输出渲染、退出码。
// 架构约束：平台相关的参数读取与进程退出仅在 cmd/main 层；本文件只做纯逻辑。

///|
// CLI 版本，与 moon.mod 保持一致。
pub fn cli_version() -> String {
  "0.1.0"
}

///|
// 帮助文本。
pub fn help_text() -> String {
  "moon-cc - Conventional Commits parser\n\n" +
  "USAGE:\n" +
  "  moon-cc <command> [options] <message>\n\n" +
  "COMMANDS:\n" +
  "  parse     Parse a commit message and output structured result\n" +
  "  lint      Validate a commit message against the specification\n" +
  "  format    Output the normalized commit message\n" +
  "  demo      Run a self-contained prototype demo\n" +
  "  --help    Show this help\n" +
  "  --version Show version\n\n" +
  "OPTIONS:\n" +
  "  --json        Output JSON for parse: stdout on success, stderr on parse failure\n" +
  "  --from-env    Read message from MOON_CC_MESSAGE environment variable\n" +
  "\n" +
  "EXAMPLES:\n" +
  "  moon-cc parse \"feat(api): add endpoint\"\n" +
  "  moon-cc lint \"fix: resolve parsing error\"\n" +
  "  moon-cc format \"feat:  add api\"\n" +
  "  moon-cc demo\n" +
  "  MOON_CC_MESSAGE=\"feat: add api\" moon-cc lint --from-env\n"
}

///|
// 命令执行结果：输出文本与建议退出码。
pub struct CliResult {
  output : String
  is_error : Bool
  exit_code : Int32
}

///|
fn ok(text : String) -> CliResult {
  CliResult::{ output: text, is_error: false, exit_code: 0, }
}

///|
fn err(text : String, code : Int32) -> CliResult {
  CliResult::{ output: text, is_error: true, exit_code: code, }
}

///|
// 渲染人类可读的解析结果。
fn render_human(c : @cc.Commit) -> String {
  let scope = match c.scope {
    Some(s) => s
    None => "(none)"
  }
  "kind: " +
  c.kind +
  "\n" +
  "scope: " +
  scope +
  "\n" +
  "breaking: " +
  (if c.breaking { "true" } else { "false" }) +
  "\n" +
  "description: " +
  c.description +
  "\n" +
  "footers: " +
  c.footers.length().to_string()
}

///|
// parse 子命令。
fn run_parse(args : ArrayView[String], message : String) -> CliResult {
  let want_json = args.contains("--json")
  match @cc.parse(message) {
    Ok(c) =>
      if want_json {
        ok(@cc.to_json_string(c))
      } else {
        ok(render_human(c))
      }
    Err(e) =>
      if want_json {
        err(@cc.error_to_json_string(e), 1)
      } else {
        err(e.diagnostic().render(), 1)
      }
  }
}

///|
// lint 子命令：校验通过输出 OK，失败输出诊断并返回退出码 1。
fn run_lint(message : String) -> CliResult {
  match @cc.parse(message) {
    Ok(_) => ok("OK")
    Err(e) => err(e.diagnostic().render(), 1)
  }
}

///|
// format 子命令：输出规范化提交文本。
fn run_format(message : String) -> CliResult {
  match @cc.parse(message) {
    Ok(c) => ok(@cc.stringify(c))
    Err(e) => err(e.diagnostic().render(), 1)
  }
}

///|
// 单条演示用例：展示解析、破坏性判定、JSON 与归一化往返。
// 演示文本均为本项目自撰，未使用规范原文示例。
fn demo_case(message : String) -> String {
  match @cc.parse(message) {
    Ok(c) =>
      "INPUT : " +
      message +
      "\n" +
      "KIND  : " +
      c.kind +
      "\n" +
      "BREAK : " +
      (if c.breaking { "true" } else { "false" }) +
      "\n" +
      "JSON  : " +
      @cc.to_json_string(c) +
      "\n" +
      "ROUND : " +
      @cc.stringify(c) +
      "\n\n"
    Err(e) => "ERROR : " + e.diagnostic().render() + "\n\n"
  }
}

///|
// 一键原型演示：无需输入即可运行，覆盖基本解析、破坏性标记与多行 footer。
fn run_demo() -> CliResult {
  ok(
    "moon-cc - runnable prototype\n\n" +
    demo_case("feat(api): add endpoint") +
    demo_case("feat(api)!: replace legacy endpoint") +
    demo_case(
      "fix: handle empty payload\n\nBREAKING CHANGE: drop legacy interface\nMigrate callers before upgrading.",
    ),
  )
}

///|
// 输入源解析后的分发：位置参数消息与 --from-env 环境变量互斥。
// 规则：
//   1) 未指定 --from-env 时，环境变量一律忽略，行为与 dispatch 完全一致；
//   2) 指定 --from-env 时，环境变量优先，位置参数中的消息词被丢弃（保留子命令与其它选项），
//      避免两条消息被空格拼接成一条错误输入而不报错；
//   3) 指定 --from-env 但环境变量缺失时，按参数错误处理（退出码 2），
//      而不是报“提交信息不能为空”，以免掩盖真实原因。
pub fn dispatch_with_env(
  args : Array[String],
  env_message : String?,
) -> CliResult {
  if !args.contains("--from-env") {
    return dispatch(args)
  }
  match env_message {
    None =>
      err(
        "error: --from-env requires MOON_CC_MESSAGE to be set\n" + help_text(),
        2,
      )
    Some(msg) => {
      // `--from-env` 是选项，不是子命令：单独给出时不能把它（或环境变量里的消息）
      // 当作 args[0] 交给 dispatch，否则会报 "unknown command" 这一误导性错误。
      if args.length() == 0 || args[0] == "--from-env" {
        return err("error: missing command\n" + help_text(), 2)
      }
      dispatch_message(args, Some(msg))
    }
  }
}

///|
// 命令分发：args 为不含程序路径的参数数组。
pub fn dispatch(args : Array[String]) -> CliResult {
  dispatch_message(args, None)
}

///|
fn dispatch_message(args : Array[String], env_message : String?) -> CliResult {
  if args.length() == 0 {
    return err("error: missing command\n" + help_text(), 2)
  }
  let cmd = args[0]
  if cmd == "--help" || cmd == "-h" {
    return ok(help_text())
  }
  if cmd == "--version" || cmd == "-V" {
    return ok("moon-cc " + cli_version())
  }
  if cmd == "demo" {
    // demo 不接受消息或选项。旧实现直接返回演示结果，`demo --bogus` 退出码仍为 0，
    // 与「未知选项不得静默忽略」的规则不一致。
    if args.length() > 1 {
      return err(
        "error: demo does not accept arguments or options\n" + help_text(),
        2,
      )
    }
    return run_demo()
  }
  if cmd == "parse" || cmd == "lint" || cmd == "format" {
    if args.length() < 2 {
      return err("error: missing message for " + cmd + "\n" + help_text(), 2)
    }
    // 选项白名单：--json 仅 parse 消费，--from-env 由 dispatch_with_env 处理。
    // 其余以 "--" 开头的参数按未知选项报错：原实现一律过滤，会把消息中的词静默丢弃
    // （如 `lint fix: support --verbose flag` 被解析为 `support flag`，退出码仍为 0）。
    // `--json` 对 lint / format 无输出格式可切换，若继续接受会让调用方拿到纯文本却以为
    // 是 JSON（退出码仍为 0），因此按参数错误拒绝，而不是静默忽略。
    let words : Array[String] = []
    let unknown : Array[String] = []
    for a in args[1:] {
      if a.has_prefix("--") {
        if a == "--json" {
          if cmd != "parse" {
            return err(
              "error: option '--json' is only valid for parse\n" + help_text(),
              2,
            )
          }
        } else if a != "--from-env" {
          unknown.push(a)
        }
      } else {
        words.push(a)
      }
    }
    if unknown.length() > 0 {
      return err(
        "error: unknown option '" + unknown[0] + "'\n" + help_text(),
        2,
      )
    }
    let message = match env_message {
      Some(msg) => msg
      None => {
        if words.length() == 0 {
          return err(
            "error: missing message for " + cmd + "\n" + help_text(),
            2,
          )
        }
        words.join(" ")
      }
    }
    if cmd == "parse" {
      return run_parse(args[1:], message)
    }
    if cmd == "lint" {
      return run_lint(message)
    }
    return run_format(message)
  }
  err("error: unknown command '" + cmd + "'\n" + help_text(), 2)
}

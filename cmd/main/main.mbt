///|
// moon-cc CLI 入口：读取命令行参数，调用 CLI 逻辑层，按结果输出到 stdout/stderr 并控制退出码。
// 运行方式：moon run cmd/main -- <command> [options] <message>
// 构建 native 可执行文件：moon build --target native

fn main {
  let argv = @env.args()
  // @env.args() 第 0 项为程序路径，CLI 层只处理其后的参数
  let args = if argv.length() > 0 { argv[1:].to_owned() } else { [] }

  // 平台相关输入：仅在需要时读取环境变量；输入源的优先级与冲突处理在 CLI 逻辑层（dispatch_with_env）
  let env_message = if args.contains("--from-env") {
    @env.get_env_var("MOON_CC_MESSAGE")
  } else {
    None
  }

  let result = @cli.dispatch_with_env(args, env_message)

  if result.is_error {
    eprintln(result.output)
  } else {
    println(result.output)
  }

  if result.exit_code != 0 {
    @env.exit(result.exit_code)
  }
}

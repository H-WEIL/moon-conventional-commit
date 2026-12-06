///|
// 最小可运行示例：演示 parse / is_breaking / stringify / to_json_string。
// 运行命令：moon run cmd/main

fn main {
  let messages = [
    "feat: add api", "fix(api): repair parser", "feat!: drop support for Node 6",
    "feat(api)!: send an email to the customer when a product is shipped", "chore: allow a BREAKING CHANGE footer demo",
  ]

  for message in messages {
    match @cc.parse(message) {
      Ok(c) => {
        println("INPUT : " + message)
        println("KIND  : " + c.kind)
        println(
          "BREAK : " + (if @cc.is_breaking(c) { "true" } else { "false" }),
        )
        println("JSON  : " + @cc.to_json_string(c))
        println("ROUND : " + @cc.stringify(c))
        println("")
      }
      Err(e) => println("ERROR : " + e.diagnostic().render())
    }
  }
}

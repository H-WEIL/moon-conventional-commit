///|
// 第三方模块调用示例：仅依赖核心库公开 API，不依赖 CLI。

pub fn describe(message : String) -> String {
  match @cc.parse(message) {
    Err(e) => "ERROR: " + e.diagnostic().render()
    Ok(c) => {
      let scope = match c.scope {
        Some(s) => s
        None => "global"
      }
      "type=" +
      c.kind +
      " scope=" +
      scope +
      " breaking=" +
      (if @cc.is_breaking(c) { "yes" } else { "no" })
    }
  }
}

///|
// 可执行演示：moon run examples/library-usage
fn main {
  println(describe("feat(api): add endpoint"))
  println(describe("fix: handle empty payload"))
}

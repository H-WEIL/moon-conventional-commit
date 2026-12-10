///|
// 可执行演示：moon run examples/semver/cmd/main
// 库实现与测试位于 examples/semver，本包仅作为入口。
fn main {
  let samples : Array[String] = [
    "feat: add endpoint", "fix: handle empty payload", "feat!: replace legacy endpoint",
  ]
  for m in samples {
    match @suggest.suggest(m) {
      Ok(b) => println(@suggest.bump_to_string(b))
      Err(e) => println("ERROR: " + e)
    }
  }
  println("all=" + @suggest.bump_to_string(@suggest.suggest_all(samples)))
}

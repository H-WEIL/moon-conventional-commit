///|
// 语义化版本升级建议示例。
// 规则（Conventional Commits 与 SemVer 对应关系）：
//   - Breaking Change -> major
//   - feat            -> minor
//   - fix             -> patch
//   - 其他类型        -> 由调用方策略决定（此处返回 none）
//
// 本模块是独立示例，不耦合核心解析器；仅通过公开 API 读取 Commit。

///|
pub enum Bump {
  Major
  Minor
  Patch
  None
}

///|
pub fn bump_to_string(b : Bump) -> String {
  match b {
    Major => "major"
    Minor => "minor"
    Patch => "patch"
    None => "none"
  }
}

///|
// 根据一条提交信息给出版本升级建议。
pub fn suggest(message : String) -> Result[Bump, String] {
  match @cc.parse(message) {
    Err(e) => Err(e.diagnostic().render())
    Ok(c) =>
      if @cc.is_breaking(c) {
        Ok(Major)
      } else {
        match c.kind.to_lower() {
          "feat" => Ok(Minor)
          "fix" => Ok(Patch)
          _ => Ok(None)
        }
      }
  }
}

///|
// 根据多条提交信息给出最高级别建议。
//
// 行为说明：非法提交信息在本示例中被静默忽略（`suggest` 返回 Err 时不参与比较），
// 因此全为非法输入时结果为 None。需要严格处理错误时，请对单条调用 `suggest` 并检查 Result。
pub fn suggest_all(messages : Array[String]) -> Bump {
  let mut best = None
  for m in messages {
    match suggest(m) {
      Ok(Major) => return Major
      Ok(Minor) => best = Minor
      Ok(Patch) =>
        match best {
          None => best = Patch
          _ => ()
        }
      _ => ()
    }
  }
  best
}

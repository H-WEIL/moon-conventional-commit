///|
// header 解析（渐进 2/4）：加入 scope。! 与完整校验后续提交补全。
struct Header {
  kind : String
  scope : String?
  breaking : Bool
  description : String
}

///|
pub fn Header::is_breaking(self : Header) -> Bool { self.breaking }

///|
fn slice(s : String, from : Int, to : Int) -> String { s[from:to].to_owned() }

///|
pub fn parse_header(line : String) -> Result[Header, ParseError] {
  let text = line.trim().to_owned()
  let colon = match text.find(":") {
    Some(i) => i
    None => return Err(MissingColonSpace(diag(1, 1, 0, ":", "", "header 需要冒号分隔")))
  }
  let left = slice(text, 0, colon)
  let desc = slice(text, colon + 1, text.length()).trim().to_owned()
  let mut scope : String? = None
  let mut core = left
  match core.find("(") {
    Some(open) => {
      let close = match core.find(")") {
        Some(c) => c
        None => return Err(UnclosedScope(diag(1, open + 1, open, ")", "", "scope 需闭合")))
      }
      scope = Some(slice(core, open + 1, close))
      core = slice(core, 0, open)
    }
    None => ()
  }
  let kind = core.trim().to_owned()
  Ok({ kind, scope, breaking: false, description: desc })
}

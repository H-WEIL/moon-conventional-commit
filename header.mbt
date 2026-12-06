///|
// header 解析（渐进 1/4）：type: description。scope / ! 后续提交补全。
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
  let kind = slice(text, 0, colon).trim().to_owned()
  let desc = slice(text, colon + 1, text.length()).trim().to_owned()
  Ok({ kind, scope: None, breaking: false, description: desc })
}

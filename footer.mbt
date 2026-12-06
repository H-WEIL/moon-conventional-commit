///|
// footer 解析（渐进 1/4）：token / separator。多行 value 与破坏性变更后续补全。
pub fn parse_footers(lines : Array[String]) -> Array[Footer] {
  let footers : Array[Footer] = []
  for ln in lines {
    let t = ln.trim().to_owned()
    if t == "" { continue }
    match split_footer_line(t) {
      Some(f) => footers.push(f)
      None => ()
    }
  }
  footers
}

///|
fn split_footer_line(t : String) -> Footer? {
  match t.find(": ") {
    Some(pos) => Some(Footer::{ token: t[:pos].to_owned(), separator: ": ", value: t[pos + 2:].to_owned() })
    None => match t.find(" #") {
      Some(pos) => Some(Footer::{ token: t[:pos].to_owned(), separator: " #", value: t[pos + 2:].to_owned() })
      None => None
    }
  }
}

///|
pub fn has_breaking_footer(footers : Array[Footer]) -> Bool {
  ignore(footers)
  false
}

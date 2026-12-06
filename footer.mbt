///|
// footer 解析（渐进 3/4）：识别 BREAKING CHANGE 页脚。同义词后续补全。
pub fn parse_footers(lines : Array[String]) -> Array[Footer] {
  let footers : Array[Footer] = []
  let mut current : Footer? = None
  for ln in lines {
    let t = ln.trim().to_owned()
    if t == "" {
      match current {
        Some(f) => { footers.push(f); current = None }
        None => ()
      }
      continue
    }
    let is_continuation = ln.length() > 0 && (ln[:1] == " " || ln[:1] == "\t")
    if is_continuation {
      match current {
        Some(f) => current = Some(Footer::{
          token: f.token,
          separator: f.separator,
          value: f.value + "\n" + t,
        })
        None => ()
      }
      continue
    }
    match current {
      Some(f) => footers.push(f)
      None => ()
    }
    current = split_footer_line(t)
  }
  match current {
    Some(f) => footers.push(f)
    None => ()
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
  for footer in footers {
    if footer.token == "BREAKING CHANGE" { return true }
  }
  false
}

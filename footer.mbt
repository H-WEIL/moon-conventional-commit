///|
// footer：<token><separator><value>，separator 为 ": " 或 " #"，value 可多行。

///|
pub fn parse_footers(lines : Array[String]) -> Array[Footer] {
  let footers : Array[Footer] = []
  let mut current : Footer? = None

  for ln in lines {
    let t = ln.trim().to_owned()
    if t == "" {
      // footer 段内空行：结束当前 footer 的多行续接
      match current {
        Some(f) => {
          footers.push(f)
          current = None
        }
        None => ()
      }
      continue
    }

    let is_continuation = ln.length() > 0 && (ln[:1] == " " || ln[:1] == "\t")
    if is_continuation {
      // 续行：追加到上一个 footer 的 value
      match current {
        Some(f) =>
          current = Some(Footer::{
            token: f.token,
            separator: f.separator,
            value: f.value + "\n" + t,
          })
        None => ()
      }
      continue
    }

    // 先 flush 上一个 footer
    match current {
      Some(f) => footers.push(f)
      None => ()
    }

    // 解析新 footer 行：优先 ": "，其次 " #"
    let parsed = split_footer_line(t)
    current = parsed
  }

  match current {
    Some(f) => footers.push(f)
    None => ()
  }
  footers
}

///|
// 把一行拆成 Footer。无分隔符时返回 None。
fn split_footer_line(t : String) -> Footer? {
  match t.find(": ") {
    Some(pos) => {
      let token = t[:pos].to_owned()
      let value = t[pos + 2:].to_owned()
      Some(Footer::{ token, separator: ": ", value, })
    }
    None =>
      match t.find(" #") {
        Some(pos) => {
          let token = t[:pos].to_owned()
          let value = t[pos + 2:].to_owned()
          Some(Footer::{ token, separator: " #", value, })
        }
        None => None
      }
  }
}

///|
// 判断是否存在破坏性变更 footer。
pub fn has_breaking_footer(footers : Array[Footer]) -> Bool {
  for footer in footers {
    if footer.token == "BREAKING CHANGE" || footer.token == "BREAKING-CHANGE" {
      return true
    }
  }
  false
}

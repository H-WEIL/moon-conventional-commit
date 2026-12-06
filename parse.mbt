///|
// 顶层解析入口与核心 API。

///|
pub fn parse(message : String) -> Result[Commit, ParseError] {
  if message.trim() == "" {
    return Err(EmptyMessage(diag(1, 1, 0, "header", "", hint_empty_message())))
  }

  let lines = split_lines(message)
  if lines.length() == 0 {
    return Err(EmptyMessage(diag(1, 1, 0, "header", "", hint_empty_message())))
  }

  match parse_header(lines[0]) {
    Err(e) => Err(e)
    Ok(header) => {
      let rest = lines[1:].to_owned()
      let body = collect_body(rest)
      let footers = parse_footers(rest)
      let breaking = header.is_breaking() || has_breaking_footer(footers)
      Ok(Commit::{
        kind: header.kind,
        scope: header.scope,
        breaking,
        description: header.description,
        body,
        footers,
      })
    }
  }
}

///|
// 按 \n 拆分，兼容 \r\n；空行保留为空字符串。
fn split_lines(message : String) -> Array[String] {
  let normalized = message.replace(old="\r\n", new="\n")
  normalized.split("\n").map(s => s.to_owned()).collect()
}

///|
pub fn is_breaking(c : Commit) -> Bool {
  c.breaking
}

///|
// 把 Commit 还原为规范形式，供往返一致性测试使用。
pub fn stringify(c : Commit) -> String {
  let mut out = c.kind
  match c.scope {
    Some(scope) => out = out + "(" + scope + ")"
    None => ()
  }
  if c.breaking {
    out = out + "!"
  }
  out = out + ": " + c.description
  match c.body {
    Some(body) => out = out + "\n\n" + body
    None => ()
  }
  for footer in c.footers {
    out = out + "\n" + footer.token + footer.separator + footer.value
  }
  out
}

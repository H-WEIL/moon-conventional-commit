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
      let footer_start = find_footer_start(rest)
      let body = collect_body_lines(rest[:footer_start])
      let footers = collect_footers(rest[footer_start:])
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
// 注意：MoonBit 的 String::replace 仅替换首个匹配，必须用 replace_all 才能
// 处理多段 CRLF 文本，否则第二段及之后的 \r 会残留在 body / footer 中。
fn split_lines(message : String) -> Array[String] {
  let normalized = message.replace_all(old="\r\n", new="\n")
  normalized.split("\n").map(s => s.to_owned()).collect()
}

///|
pub fn is_breaking(c : Commit) -> Bool {
  c.breaking
}

///|
// 便捷 API：判断提交信息是否合法（等价 parse 返回 Ok）。
pub fn is_valid(message : String) -> Bool {
  match parse(message) {
    Ok(_) => true
    Err(_) => false
  }
}

///|
// 便捷 API：获取 footer 列表（无 footer 时返回空数组）。
pub fn footers_of(c : Commit) -> Array[Footer] {
  c.footers
}

///|
// 便捷 API：获取破坏性变更描述（仅取 BREAKING CHANGE / BREAKING-CHANGE footer 的 value）。
//
// 注意：若破坏性仅由 `!` 标记（如 `feat!: x`）、无对应 footer，本函数返回 None。
// 按规范第 13 条，该场景由 header 的 description 承担描述职责，故需该信息时应读取
// `c.description`；不要据此函数为 None 判断「非破坏性」，判断请用 `is_breaking`。
pub fn breaking_description(c : Commit) -> String? {
  for f in c.footers {
    if f.token == "BREAKING CHANGE" || f.token == "BREAKING-CHANGE" {
      return Some(f.value)
    }
  }
  None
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
  // footer 段必须以空行开头（规范第 8 条；对应 commitlint 的 footer-leading-blank）。
  // 无论是否存在 body，首个 footer 前都补空行；footer 之间用单换行分隔。
  let mut first_footer = true
  for footer in c.footers {
    if first_footer {
      out = out + "\n\n"
    } else {
      out = out + "\n"
    }
    first_footer = false
    out = out + footer.token + footer.separator + footer.value
  }
  out
}

///|
// footer：<token><separator><value>，separator 为 ": " 或 " #"，value 可多行。
//
// 规范依据（Conventional Commits 1.0.0）：
//   - 第 8 条：footer = word token + ": " 或 " #" + value
//   - 第 9 条：token 用 '-' 代替空白；BREAKING CHANGE 是唯一例外
//   - 第 10 条：value 可含空格与换行，遇到下一个合法 footer token/separator 时终止
//   - 第 16 条：BREAKING-CHANGE 等价于 BREAKING CHANGE

///|
// ASCII 码点判断：用字符串切片比较，避免 Char API 差异。
fn is_ascii_char(s : String, idx : Int32, c : String) -> Bool {
  idx >= 0 && idx < s.length() && s[idx:idx + 1].to_owned() == c
}

///|
// 判断字符是否为 ASCII 字母、数字或连字符。
fn is_token_char(ch : String) -> Bool {
  let chars = [
    "a", "b", "c", "d", "e", "f", "g", "h", "i", "j", "k", "l", "m", "n", "o", "p",
    "q", "r", "s", "t", "u", "v", "w", "x", "y", "z", "A", "B", "C", "D", "E", "F",
    "G", "H", "I", "J", "K", "L", "M", "N", "O", "P", "Q", "R", "S", "T", "U", "V",
    "W", "X", "Y", "Z", "0", "1", "2", "3", "4", "5", "6", "7", "8", "9", "-",
  ]
  for c in chars {
    if ch == c {
      return true
    }
  }
  false
}

///|
// 校验 footer token 是否合法。
// 规则：非空、仅含 ASCII 字母数字与连字符，或为 BREAKING CHANGE 例外。
pub fn is_valid_footer_token(token : String) -> Bool {
  if token == "BREAKING CHANGE" || token == "BREAKING-CHANGE" {
    return true
  }
  if token == "" {
    return false
  }
  for i = 0; i < token.length(); i = i + 1 {
    let ch = token[i:i + 1].to_owned()
    if !is_token_char(ch) {
      return false
    }
  }
  true
}

///|
// 在行中查找合法 footer 的分隔位置。
// 返回 (token, separator, value_start)；无合法 token 时返回 None。
fn find_footer_separator(t : String) -> (String, String, Int32)? {
  // 优先 ": "，其次 " #"
  let sep_candidates = [": ", " #"]
  for sep in sep_candidates {
    let pos_opt = t.find(sep)
    match pos_opt {
      Some(pos) => {
        let token = t[:pos].to_owned()
        if is_valid_footer_token(token) {
          // 规范第 12 条：BREAKING CHANGE 作为 footer 时必须使用「冒号 + 空格」，
          // 不接受 ` #` 形式；否则 `BREAKING CHANGE #1` 会被误判为破坏性变更。
          if sep == " #" &&
            (token == "BREAKING CHANGE" || token == "BREAKING-CHANGE") {
            continue
          }
          return Some((token, sep, pos + 2))
        }
      }
      None => ()
    }
  }
  None
}

///|
// 尝试把一行解析为合法 footer。
pub fn parse_footer_line(line : String) -> Footer? {
  let t = line.trim().to_owned()
  if t == "" {
    return None
  }
  match find_footer_separator(t) {
    Some((token, sep, vstart)) => {
      let value = t[vstart:].to_owned()
      // 空 value 不构成 footer：与 `Refs: `（trim 后已无法匹配分隔符）保持同一策略，
      // 避免 `Refs #` 产生一个无信息的空尾注。
      if value == "" {
        return None
      }
      Some(Footer::{ token, separator: sep, value, })
    }
    None => None
  }
}

///|
// 判断一行是否为 footer 起始行（供 body.mbt 使用）。
pub fn is_footer_start(line : String) -> Bool {
  // 以空白开头的行是续行，不是起始行
  if line.length() > 0 &&
    (is_ascii_char(line, 0, " ") || is_ascii_char(line, 0, "\t")) {
    return false
  }
  match parse_footer_line(line) {
    Some(_) => true
    None => false
  }
}

///|
// 从剩余行中解析 footers。
// value 终止条件：仅遇到下一个合法 footer 起始行（规范第 10 条）。空行属于 value
// 的一部分，不终止 footer；否则 `Refs: 1` 之后隔一个空行的正文会被静默丢弃。
pub fn parse_footers(lines : Array[String]) -> Array[Footer] {
  collect_footers(lines[find_footer_start(lines):])
}

///|
fn collect_footers(lines : ArrayView[String]) -> Array[Footer] {
  let footers : Array[Footer] = []
  let mut current : Footer? = None
  // 空行先挂起，遇到续行时按数量补回；遇到下一条 footer 或文本结束时丢弃，
  // 避免尾部空行被写进 value。
  let mut pending_blanks = 0

  for ln in lines {
    // 合法 footer 起始行：flush 上一个，开启新的。
    // 进入 footer 段后，以合法的非缩进 token 行开启下一条 footer。
    // 缩进行和普通文本继续归入当前值。
    let start_opt = if is_footer_start(ln) {
      parse_footer_line(ln)
    } else {
      None
    }
    match start_opt {
      Some(f) => {
        match current {
          Some(prev) => footers.push(prev)
          None => ()
        }
        current = Some(f)
        pending_blanks = 0
        continue
      }
      None => ()
    }

    let t = ln.trim().to_owned()
    if t == "" {
      // 空行：挂起，待确认后面是否还有续行。
      if current is Some(_) {
        pending_blanks = pending_blanks + 1
      }
      continue
    }

    // 非 footer 行：有 current 则作为 value 续行（支持无缩进续行）。
    // 续行保留原始缩进：footer value 允许包含换行，缩进属于内容的一部分，
    // 统一 trim 会让 `format` 静默改写代码块等结构化 value。
    match current {
      Some(f) => {
        let mut value = f.value
        let mut i = 0
        while i <= pending_blanks {
          value = value + "\n"
          i = i + 1
        }
        value = value + ln
        current = Some(Footer::{
          token: f.token,
          separator: f.separator,
          value,
        })
        pending_blanks = 0
      }
      None => ()
    }
  }

  match current {
    Some(f) => footers.push(f)
    None => ()
  }
  footers
}

///|
// 判断是否存在破坏性变更 footer（大小写敏感，符合规范第 15 条例外）。
pub fn has_breaking_footer(footers : Array[Footer]) -> Bool {
  for footer in footers {
    if footer.token == "BREAKING CHANGE" || footer.token == "BREAKING-CHANGE" {
      return true
    }
  }
  false
}

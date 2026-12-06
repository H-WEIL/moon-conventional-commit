///|
// header 解析：<type>(optional scope)[!]: <description>
// 纯字符串处理，无外部依赖。当前工具链已验证的 API：find / substring / trim / [:]。

struct Header {
  kind : String
  scope : String?
  breaking : Bool
  description : String
}

///|
pub fn Header::is_breaking(self : Header) -> Bool {
  self.breaking
}

///|
// 取字符级子串：用码点索引切片，避免 Char 转换。
fn slice(s : String, from : Int32, to : Int32) -> String {
  s[from:to].to_owned()
}

///|
// 判断某个字符（按码点索引）是否为指定 ASCII 字符。
fn is_ascii_at(s : String, idx : Int32, ch : String) -> Bool {
  if idx < 0 || idx >= s.length() {
    return false
  }
  slice(s, idx, idx + 1) == ch
}

///|
pub fn parse_header(line : String) -> Result[Header, ParseError] {
  let text = line.trim().to_owned()
  if text == "" {
    return Err(EmptyMessage(diag(1, 1, 0, "header", "", hint_empty_message())))
  }

  // 1. 找冒号
  let colon_opt = text.find(":")
  let colon = match colon_opt {
    Some(i) => i
    None =>
      return Err(
        MissingColonSpace(
          diag(
            1,
            text.length() + 1,
            text.length(),
            ":",
            "",
            hint_missing_colon_space(),
          ),
        ),
      )
  }

  let left = slice(text, 0, colon)
  let desc = slice(text, colon + 1, text.length()).trim().to_owned()

  // 2. description 非空
  if desc == "" {
    return Err(
      EmptyDescription(
        diag(
          1,
          colon + 2,
          colon + 1,
          "description",
          "",
          hint_empty_description(),
        ),
      ),
    )
  }

  // 3. 解析左侧：type(scope)[!]
  let mut breaking = false
  let mut core = left

  // 破坏性标记 ! 可能在末尾（feat!: / feat(api)!:）
  if core.length() > 0 && is_ascii_at(core, core.length() - 1, "!") {
    breaking = true
    core = slice(core, 0, core.length() - 1)
  }

  // scope
  let mut scope : String? = None
  let open_opt = core.find("(")
  match open_opt {
    Some(open) => {
      let close_opt = core.find(")")
      let close = match close_opt {
        Some(c) => c
        None =>
          return Err(
            UnclosedScope(
              diag(1, open + 1, open, ")", "", hint_unclosed_scope()),
            ),
          )
      }
      if close < open {
        return Err(
          UnclosedScope(diag(1, open + 1, open, ")", "", hint_unclosed_scope())),
        )
      }
      scope = Some(slice(core, open + 1, close))
      // type 是 '(' 之前的部分
      core = slice(core, 0, open)
    }
    None => ()
  }

  let kind = core.trim().to_owned()
  if kind == "" {
    return Err(MissingType(diag(1, 1, 0, "type", "", hint_missing_type())))
  }

  Ok({ kind, scope, breaking, description: desc, })
}

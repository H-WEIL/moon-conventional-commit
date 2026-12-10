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
// 判断 scope 右括号后的剩余文本是否为「多重 scope」形态：形如 "(b)"。
// 仅用于保留既有宽松策略：`feat(a)(b): x` 解析为 scope = "a"，"(b)" 被忽略。
// 其他任何后缀（含多余 `!`、普通字符）都不允许，否则会被静默丢弃。
fn is_extra_scope_suffix(s : String) -> Bool {
  let t = s.trim().to_owned()
  if t.length() < 2 {
    return false
  }
  if !is_ascii_at(t, 0, "(") || !is_ascii_at(t, t.length() - 1, ")") {
    return false
  }
  for i = 1; i < t.length() - 1; i = i + 1 {
    if is_ascii_at(t, i, "(") || is_ascii_at(t, i, ")") {
      return false
    }
  }
  true
}

///|
pub fn parse_header(line : String) -> Result[Header, ParseError] {
  // 保留原始行用于冒号后空格判断（trim 会吃掉尾部空格，导致 "feat: " 被误判缺空格）
  let raw = line
  if raw.trim() == "" {
    return Err(EmptyMessage(diag(1, 1, 0, "header", "", hint_empty_message())))
  }

  // 1. 找冒号，并校验冒号后必须有空格（规范第 1、5 条）。
  // 索引口径必须统一为 raw（原始行）：若用 trim 后的 text 求 colon、再用 raw
  // 切片，当前导存在空白时两套索引错位，诊断的 got / column / offset 会失真。
  // 前导空白按既有宽松策略接受：left 切片后统一 trim。
  let colon_opt = raw.find(":")
  let colon = match colon_opt {
    Some(i) => i
    None =>
      return Err(
        MissingColonSpace(
          diag(
            1,
            raw.length() + 1,
            raw.length(),
            ":",
            raw,
            hint_missing_colon_space(),
          ),
        ),
      )
  }

  let after_colon = colon + 1
  // 行尾即冒号：此时既没有空格也没有 description，报 EmptyDescription 比
  // `expected : , got :` 更贴近实际原因（`feat:x` 仍走下面的缺空格分支）。
  if after_colon >= raw.length() {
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
  let has_space = is_ascii_at(raw, after_colon, " ")
  if !has_space {
    // 冒号后无空格：保留实际片段，便于诊断展示
    let actual = slice(raw, colon, raw.length())
    return Err(
      MissingColonSpace(
        diag(1, colon + 1, colon, ": ", actual, hint_missing_colon_space()),
      ),
    )
  }

  let left = slice(raw, 0, colon)
  let desc = slice(raw, after_colon + 1, raw.length()).trim().to_owned()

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

  // 破坏性标记 ! 可能在末尾（feat!: / feat(api)!:）。
  // 规范第 13 条要求 ! 紧跟 type 或 scope：若 ! 前是空白（如 `feat(api) !: x`），
  // 旧实现会移除末尾 ! 并把空格当作普通后缀丢弃，导致非法输入被接受。
  if core.length() > 0 && is_ascii_at(core, core.length() - 1, "!") {
    let bang_pos = core.length() - 1
    if bang_pos > 0 &&
      (
        is_ascii_at(core, bang_pos - 1, " ") ||
        is_ascii_at(core, bang_pos - 1, "\t")
      ) {
      return Err(
        MissingColonSpace(
          diag(
            1,
            bang_pos + 1,
            bang_pos,
            "!",
            slice(core, bang_pos, core.length()),
            "破坏性标记 ! 必须紧跟 type 或 scope，且位于冒号之前",
          ),
        ),
      )
    }
    breaking = true
    core = slice(core, 0, bang_pos)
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
              diag(
                1,
                open + 1,
                open,
                ")",
                slice(core, open, core.length()),
                hint_unclosed_scope(),
              ),
            ),
          )
      }
      if close < open {
        return Err(
          UnclosedScope(
            diag(
              1,
              open + 1,
              open,
              ")",
              slice(core, open, core.length()),
              hint_unclosed_scope(),
            ),
          ),
        )
      }
      // 与 type 的 trim 策略保持一致：宽松接受括号内多余空白，规范化后去除。
      // 但括号内部再出现 '(' 或 ')' 属于嵌套/越界，不是空白宽松范畴：若接受，
      // `feat(a(b)): x` 会得到 scope = "a(b"，stringify 输出 `feat(a(b): x`，
      // 生成一个自身不合法的 header。此处按 UnclosedScope 拒绝。
      let scope_text = slice(core, open + 1, close).trim().to_owned()
      match scope_text.find("(") {
        Some(_) =>
          return Err(
            UnclosedScope(
              diag(
                1,
                open + 1,
                open,
                ")",
                slice(core, open, core.length()),
                hint_unclosed_scope(),
              ),
            ),
          )
        None => ()
      }
      match scope_text.find(")") {
        Some(_) =>
          return Err(
            UnclosedScope(
              diag(
                1,
                open + 1,
                open,
                ")",
                slice(core, open, core.length()),
                hint_unclosed_scope(),
              ),
            ),
          )
        None => ()
      }
      // 右括号与冒号之间只允许空串或紧邻的 `!`（后者已在上面消费）。
      // 旧实现直接 `core = slice(core, 0, open)`，把 `)` 之后的文本整体丢弃：
      // `feat(api)! : x` 会变成非破坏性，`feat(api)!x: y` 会连 `x` 一起消失。
      // 多重 scope（如 `feat(a)(b): x`）是已记录的宽松策略，继续允许。
      let suffix = slice(core, close + 1, core.length())
      if suffix.trim() != "" && !is_extra_scope_suffix(suffix) {
        return Err(
          MissingColonSpace(
            diag(
              1,
              close + 2,
              close + 1,
              ":",
              suffix,
              hint_invalid_scope_suffix(),
            ),
          ),
        )
      }
      scope = Some(scope_text)
      // type 是 '(' 之前的部分
      core = slice(core, 0, open)
    }
    None => ()
  }

  let kind = core.trim().to_owned()
  if kind == "" {
    return Err(MissingType(diag(1, 1, 0, "type", "", hint_missing_type())))
  }

  // type 必须是单个词（规范：type 是一个名词）。旧实现只检查非空，`feat api: x` 会得到
  // kind = "feat api"、`feat): x` 会得到 kind = "feat)"，两者都通过 lint。
  // 仅检查 trim 后的内部字符：type 与 scope / 冒号之间的空白仍按既有宽松策略接受
  // （如 `feat (api): x` → kind = "feat"），不在此处一并收紧。
  let mut lead = 0
  while lead < core.length() &&
        (is_ascii_at(core, lead, " ") || is_ascii_at(core, lead, "\t")) {
    lead = lead + 1
  }
  for i = 0; i < kind.length(); i = i + 1 {
    if is_ascii_at(kind, i, " ") ||
      is_ascii_at(kind, i, "\t") ||
      is_ascii_at(kind, i, "(") ||
      is_ascii_at(kind, i, ")") {
      let at = lead + i
      return Err(
        MissingType(diag(1, at + 1, at, "type", kind, hint_invalid_type())),
      )
    }
  }

  // `!` 只允许出现在 type 或 scope 之后、冒号之前（规范第 13 条）。
  // 若解析后 kind 仍含 `!`（如 feat!(api)），说明位置非法。
  let bang_pos = kind.find("!")
  match bang_pos {
    Some(pos) =>
      return Err(
        MissingColonSpace(
          diag(
            1,
            pos + 1,
            pos,
            "! after type/scope",
            kind,
            "破坏性标记 ! 必须紧跟 type 或 scope，且位于冒号之前",
          ),
        ),
      )
    None => ()
  }

  Ok({ kind, scope, breaking, description: desc, })
}

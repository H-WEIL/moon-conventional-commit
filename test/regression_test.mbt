///|
// 回归测试：阶段一修复的五个已复现缺陷、独立校验发现的两处缺陷，以及
// 第三轮校验确认的两处缺陷（缩进行双重归属、stringify 缺 footer 前空行）。
test "REPRO1 body colon should stay in body" {
  let msg = "feat: improve parser\n\nThis is a normal body: extra details.\n\nReviewed-by: Alice\nRefs: #123"
  match @cc.parse(msg) {
    Ok(c) => {
      assert_eq(c.footers.length(), 2)
      match c.body {
        Some(b) => assert_eq(b.contains("normal body: extra"), true)
        None => fail("body lost")
      }
    }
    Err(_) => fail("parse failed")
  }
}

///|
test "REPRO2 json control chars valid" {
  let msg = "feat: has\bform\fchars"
  match @cc.parse(msg) {
    Ok(c) => {
      let j = @cc.to_json_string(c)
      assert_eq(j.contains("\\b"), true)
      assert_eq(j.contains("\\f"), true)
    }
    Err(_) => fail("parse failed")
  }
}

///|
test "REPRO3 unclosed scope actual nonempty" {
  match @cc.parse("feat(api: x") {
    Err(e) => assert_eq(e.diagnostic().actual == "", false)
    Ok(_) => fail("expected error")
  }
}

///|
test "REPRO4 no space after colon rejected" {
  match @cc.parse("feat:x") {
    Err(_) => ()
    Ok(_) => fail("should reject feat:x")
  }
}

///|
test "REPRO5 bang before scope rejected" {
  match @cc.parse("feat!(api): x") {
    Err(_) => ()
    Ok(_) => fail("should reject feat!(api): x")
  }
}

///|
// 独立校验回归：trim 后求 colon、raw 切片导致前导空白时诊断索引错位。
// 修复后前导空白按宽松策略接受，字段解析正确。
test "REPRO6 leading whitespace parsed consistently" {
  match @cc.parse("  feat(api): add endpoint") {
    Ok(c) => {
      assert_eq(c.kind, "feat")
      assert_eq(c.scope, Some("api"))
      assert_eq(c.description, "add endpoint")
    }
    Err(_) => fail("leading whitespace should be accepted and trimmed")
  }
}

///|
// 独立校验回归：带前导空白的非法输入，诊断 got 字段应指向真实冒号片段。
test "REPRO7 leading whitespace diagnostic accurate" {
  match @cc.parse("  feat:x") {
    Err(e) => {
      let d = e.diagnostic()
      assert_eq(d.actual == ":x", true)
      assert_eq(d.offset, 6)
    }
    Ok(_) => fail("should reject feat:x with leading whitespace")
  }
}

///|
// 诊断列号一致性回归：column 应恒等于 offset + 1（1 基列号）。
// 修复前 MissingColonSpace 传 col = colon + 2，其余四类为 offset + 1，同一 API 存在两套口径。
test "REPRO8 diagnostic column equals offset plus one" {
  let cases : Array[String] = ["", ": x", "feat:x", "feat: ", "feat(api: x"]
  for msg in cases {
    match @cc.parse(msg) {
      Err(e) => {
        let d = e.diagnostic()
        assert_eq(d.column, d.offset + 1)
      }
      Ok(_) => fail("expected error for [" + msg + "]")
    }
  }
}

///|
// 第三轮校验回归：collect_body 用 is_footer_start（排除缩进行），parse_footers 却直接
// 调 parse_footer_line（trim 后接受缩进行），导致同一缩进行同时进 body 与 footers。
// 实测症状：format 输出出现两行相同的 "Refs: 123"，二次 parse 得到 2 个 footer。
test "REPRO9 indented line not collected as footer" {
  let msg = "feat: x\n\nbody line\n  Refs: 123"
  match @cc.parse(msg) {
    Ok(c) => {
      assert_eq(c.footers.length(), 0)
      match c.body {
        Some(b) => assert_eq(b.contains("Refs: 123"), true)
        None => fail("body lost")
      }
      assert_eq(@cc.stringify(c), msg)
    }
    Err(_) => fail("parse failed")
  }
}

///|
// 第三轮校验回归：stringify 原仅在 body 存在时补一个 "\n\n"，footer 前只加 "\n"，
// 输出违反规范第 8 条（footer 段须以空行开头），且 header + footer（无 body）时同样缺空行。
test "REPRO10 blank line before footers in stringify" {
  let with_body = "feat: x\n\nbody text\n\nRefs: 1"
  match @cc.parse(with_body) {
    Ok(c) => assert_eq(@cc.stringify(c), with_body)
    Err(_) => fail("parse failed for body+footer")
  }
  let no_body = "feat: x\n\nRefs: 1\nCo-authored-by: A"
  match @cc.parse(no_body) {
    Ok(c) => assert_eq(@cc.stringify(c), no_body)
    Err(_) => fail("parse failed for header+footer")
  }
}

///|
// 第三轮校验回归：stringify 应为固定点，parse → stringify → parse → stringify
// 两次文本完全一致（覆盖缩进续行、多行 footer、空行分隔三种形态）。
test "REPRO11 stringify is fixed point" {
  let samples : Array[String] = [
    "feat: x\n\nbody line\n  Refs: 123", "feat: x\n\nbody text\n\nRefs: 1", "fix: y\n\nBREAKING CHANGE: first\nsecond line\nRefs: 2",
  ]
  for msg in samples {
    match @cc.parse(msg) {
      Ok(c) => {
        let once = @cc.stringify(c)
        match @cc.parse(once) {
          Ok(c2) => assert_eq(@cc.stringify(c2), once)
          Err(_) => fail("reparse failed for " + msg)
        }
      }
      Err(_) => fail("parse failed for " + msg)
    }
  }
}

///|
// 第四轮校验回归：header 后无空行直接跟正文时，collect_body 因找不到空行返回 None，
// 整段内容被静默丢弃；而「footer 无空行」却被接受，两者口径不一致。
// 修复后按宽松策略收集为 body；若首个非空行本身是 footer 起始行，body 仍为 None。
test "REPRO13 body without leading blank line preserved" {
  match @cc.parse("feat: x\nbody text\nmore text") {
    Ok(c) =>
      match c.body {
        Some(b) => assert_eq(b, "body text\nmore text")
        None => fail("body lost")
      }
    Err(_) => fail("parse failed for inline body")
  }
  match @cc.parse("feat: x\nRefs: 1") {
    Ok(c) => {
      match c.body {
        Some(_) => fail("body should be None when only footer follows header")
        None => ()
      }
      assert_eq(c.footers.length(), 1)
    }
    Err(_) => fail("parse failed for inline footer")
  }
}

///|
// 第五轮校验回归：type 已做 trim，scope 却未做——`feat( api ): x` 得到 scope = " api "，
// 空格会传播到 JSON、stringify 与下游使用者，且与 `feat (api): x` 的处理口径不一致。
// 修复后按同一策略规范化，stringify 输出 `feat(api): x`。
test "REPRO14 scope whitespace normalized" {
  match @cc.parse("feat( api ): x") {
    Ok(c) => {
      assert_eq(c.scope, Some("api"))
      assert_eq(@cc.stringify(c), "feat(api): x")
    }
    Err(_) => fail("scope with spaces should be accepted and normalized")
  }
}

///|
// 第一轮排查回归：scope 内部出现嵌套括号时，旧实现取首个 ')' 作为结束，
// `feat(a(b)): x` 得 scope = "a(b"，stringify 输出 `feat(a(b): x`——一个
// 自身不合法的 header。此处要求按 UnclosedScope 拒绝，并保证诊断列号口径一致。
test "REPRO15 nested parentheses in scope rejected" {
  let cases : Array[String] = ["feat(a(b)): x", "feat((a)): x"]
  for msg in cases {
    match @cc.parse(msg) {
      Err(e) => {
        let d = e.diagnostic()
        assert_eq(d.column, d.offset + 1)
      }
      Ok(_) => fail("nested scope should be rejected: " + msg)
    }
  }
  // 宽松策略边界：多重 scope 仍按既有口径接受，尾部 "(b)" 被忽略。
  match @cc.parse("feat(a)(b): x") {
    Ok(c) => assert_eq(c.scope, Some("a"))
    Err(_) => fail("multiple scope remains lenient")
  }
}

///|
// 第四轮排查回归：`)` 与 `:` 之间的后缀被整体丢弃，导致破坏性标记丢失。
// `feat(api)! : x` 旧实现得 breaking = false，`format` 输出 `feat(api): x`；
// `feat(api)!x: y` 还会连 `x` 一起丢弃。修复后只允许空串或紧邻的 `!`，
// 多重 scope 的 "(b)" 后缀仍按既有宽松策略接受。
test "REPRO16 breaking marker must be adjacent to scope" {
  let bad : Array[String] = [
    "feat(api)! : x", "feat(api) !: x", "feat(api)!x: y", "feat(api)junk: x", "feat(api)!!: x",
    "feat(a)b: x",
  ]
  for msg in bad {
    match @cc.parse(msg) {
      Err(e) => {
        let d = e.diagnostic()
        assert_eq(d.column, d.offset + 1)
      }
      Ok(_) => fail("malformed scope suffix should be rejected: " + msg)
    }
  }
  match @cc.parse("feat(api)!: x") {
    Ok(c) => assert_eq(c.breaking, true)
    Err(_) => fail("adjacent breaking marker should remain valid")
  }
  match @cc.parse("feat!: x") {
    Ok(c) => assert_eq(c.breaking, true)
    Err(_) => fail("header-level breaking marker should remain valid")
  }
  match @cc.parse("feat(api)(b): x") {
    Ok(c) => assert_eq(c.scope, Some("api"))
    Err(_) => fail("multiple scope remains lenient")
  }
}

///|
// 第九轮排查回归：footer 之后的空行被当作 footer 段终止符，空行之后的文本既不进
// body（body 已在前一 footer 处截断）也不进 footers，`format` 直接丢失该段内容。
// 规范第 10 条规定 footer value 可包含换行，仅在下一条合法 footer 处终止；
// 修复后空行属于 value，文本完整保留，且续行缩进不再被 trim 掉。
test "REPRO17 footer value keeps text after blank line" {
  let with_blank = "feat: x\n\nRefs: 1\n\ntrailing paragraph"
  match @cc.parse(with_blank) {
    Ok(c) => {
      assert_eq(c.footers.length(), 1)
      assert_eq(c.footers[0].value, "1\n\ntrailing paragraph")
      assert_eq(@cc.stringify(c), with_blank)
    }
    Err(_) => fail("parse failed for footer followed by blank line")
  }
  let indented = "feat: x\n\nRefs: 1\n  indented code"
  match @cc.parse(indented) {
    Ok(c) => {
      assert_eq(c.footers[0].value, "1\n  indented code")
      assert_eq(@cc.stringify(c), indented)
    }
    Err(_) => fail("parse failed for indented footer continuation")
  }
}

///|
// 第十轮排查回归：BREAKING CHANGE 用 ` #` 分隔符时被当作破坏性 footer，违反规范第 12 条
// （破坏性 footer 必须是 BREAKING CHANGE + 冒号 + 空格 + description）；同时 `Refs #`
// 会生成空 value footer，与 `Refs: ` 视为 body 的既有策略不一致。
test "REPRO18 breaking change requires colon separator" {
  for msg in ["feat: x\n\nBREAKING CHANGE #1", "feat: x\n\nBREAKING-CHANGE #9"] {
    match @cc.parse(msg) {
      Ok(c) => {
        assert_eq(c.breaking, false)
        assert_eq(c.footers.length(), 0)
        assert_eq(@cc.stringify(c), msg)
      }
      Err(_) => fail("hash-separated breaking footer should be plain body")
    }
  }
  // ` #` 对普通 token 仍合法，且 value 非空
  match @cc.parse("feat: x\n\nRefs #123") {
    Ok(c) => {
      assert_eq(c.breaking, false)
      assert_eq(c.footers.length(), 1)
      assert_eq(c.footers[0].separator, " #")
      assert_eq(c.footers[0].value, "123")
    }
    Err(_) => fail("hash separator should remain valid for normal tokens")
  }
  // 空 value 不构成 footer，按 body 保留
  match @cc.parse("feat: x\n\nRefs #") {
    Ok(c) => {
      assert_eq(c.footers.length(), 0)
      match c.body {
        Some(b) => assert_eq(b, "Refs #")
        None => fail("empty-value footer should be kept as body")
      }
    }
    Err(_) => fail("parse failed for empty-value footer")
  }
}

///|
// REPRO19：type 内部含空白或括号时，旧实现把整段文本当作 kind 接受，
// `feat api: x`、`feat): x` 均能通过 lint，违反 header 的 <type> 语法。
test "REPRO19 invalid type rejected" {
  let invalid : Array[String] = ["feat api: x", "feat): x", "feat\tapi: x"]
  for m in invalid {
    match @cc.parse(m) {
      Ok(_) => fail("expected invalid type rejection: " + m)
      Err(e) => assert_eq(e.diagnostic().expected, "type")
    }
  }
  // 宽松边界保持不变：type 与 scope 之间的空白仍被接受（既有策略）
  match @cc.parse("feat (api): x") {
    Ok(c) => assert_eq(c.kind, "feat")
    Err(_) => fail("space before scope remains lenient")
  }
}

///|
// REPRO20：actual 为空时 render 输出 `got .`（两个空格夹句点）；`feat:` 被误报为
// 缺冒号+空格，而实际原因是冒号后没有 description。
test "REPRO20 empty actual and trailing colon" {
  match @cc.parse("feat:") {
    Err(e) => {
      assert_eq(e.diagnostic().expected, "description")
      assert_eq(e.diagnostic().actual, "")
      assert_eq(e.diagnostic().render().contains("got (empty)"), true)
    }
    Ok(_) => fail("trailing colon should be EmptyDescription")
  }
  match @cc.parse("") {
    Err(e) => {
      let text = e.diagnostic().render()
      assert_eq(text.contains("got (empty)"), true)
      assert_eq(text.contains("got ."), false)
    }
    Ok(_) => fail("empty message should fail")
  }
}

///|
fn assert_message_roundtrip(
  message : String,
  body : String?,
  footer_value : String?,
  breaking : Bool,
  formatted : String,
) -> Unit raise {
  let commit = match @cc.parse(message) {
    Ok(commit) => commit
    Err(_) => fail("expected a valid commit")
  }
  assert_eq(commit.body, body)
  assert_eq(commit.breaking, breaking)
  match footer_value {
    Some(value) => {
      assert_eq(commit.footers.length(), 1)
      assert_eq(commit.footers[0].value, value)
    }
    None => assert_eq(commit.footers.length(), 0)
  }
  let output = @cc.stringify(commit)
  assert_eq(output, formatted)
  match @cc.parse(output) {
    Ok(reparsed) =>
      assert_eq(@cc.to_json_string(reparsed), @cc.to_json_string(commit))
    Err(_) => fail("formatted commit should parse")
  }
}

///|
test "REPRO21 missing header blank preserves both body paragraphs" {
  assert_message_roundtrip(
    "feat: x\nfirst\n\nsecond",
    Some("first\n\nsecond"),
    None,
    false,
    "feat: x\n\nfirst\n\nsecond",
  )
}

///|
test "REPRO22 first footer owns its continuation without a header blank" {
  assert_message_roundtrip(
    "feat: x\nRefs: #1\n\ncontinuation text",
    None,
    Some("#1\n\ncontinuation text"),
    false,
    "feat: x\n\nRefs: #1\n\ncontinuation text",
  )
}

///|
test "REPRO23 inline note stays in the body before the footer block" {
  let message = "feat: x\n\nSetup instructions\nNote: body text\n\nRefs: #1"
  assert_message_roundtrip(
    message,
    Some("Setup instructions\nNote: body text"),
    Some("#1"),
    false,
    message,
  )
}

///|
test "REPRO24 breaking label in prose needs a footer boundary" {
  let message = "feat: x\n\nSetup instructions\nBREAKING CHANGE: sample heading"
  assert_message_roundtrip(
    message,
    Some("Setup instructions\nBREAKING CHANGE: sample heading"),
    None,
    false,
    message,
  )
  assert_message_roundtrip(
    "feat: x\n\nSetup instructions\n\nBREAKING CHANGE: sample heading",
    Some("Setup instructions"),
    Some("sample heading"),
    true,
    "feat!: x\n\nSetup instructions\n\nBREAKING CHANGE: sample heading",
  )
}

///|
test "REPRO25 misplaced bang uses the original header position" {
  for prefix in ["", "  ", "\t", " \t "] {
    let message = prefix + "feat!(api): x"
    guard @cc.parse(message) is Err(error) else { fail("accepted " + message) }
    let d = error.diagnostic()
    assert_eq(d.line, 1)
    assert_eq(d.offset, prefix.length() + 4)
    assert_eq(d.column, prefix.length() + 5)
    assert_eq(d.expected, "! after type/scope")
    let valid = @cc.parse(prefix + "feat(api)!: x").unwrap()
    assert_eq(valid.breaking, true)
    assert_eq(valid.scope, Some("api"))
  }
}

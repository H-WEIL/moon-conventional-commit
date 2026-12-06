///|
// 非法输入与边界：验证不 panic、诊断字段完整。

test "edge: empty message" {
  match @cc.parse("") {
    Err(@cc.EmptyMessage(d)) => {
      assert_eq(d.line, 1)
      assert_eq(d.expected, "header")
      assert_eq(d.hint == "", false)
    }
    _ => fail("expected EmptyMessage")
  }
}

///|
test "edge: whitespace only" {
  match @cc.parse("   \n  ") {
    Err(@cc.EmptyMessage(_)) => ()
    _ => fail("expected EmptyMessage")
  }
}

///|
test "edge: missing colon" {
  match @cc.parse("feat api") {
    Err(@cc.MissingColonSpace(d)) => assert_eq(d.hint == "", false)
    _ => fail("expected MissingColonSpace")
  }
}

///|
test "edge: unclosed scope" {
  match @cc.parse("feat(api: x") {
    Err(@cc.UnclosedScope(d)) => assert_eq(d.hint == "", false)
    _ => fail("expected UnclosedScope")
  }
}

///|
test "edge: empty description" {
  match @cc.parse("feat: ") {
    Err(@cc.EmptyDescription(d)) => assert_eq(d.hint == "", false)
    _ => fail("expected EmptyDescription")
  }
}

///|
test "edge: chinese description" {
  match @cc.parse("feat: 增加中文说明") {
    Ok(c) => assert_eq(c.description, "增加中文说明")
    Err(_) => fail("expected Ok")
  }
}

///|
test "roundtrip: parse then stringify" {
  let source = "fix(api): repair parser"
  match @cc.parse(source) {
    Ok(c) => assert_eq(@cc.stringify(c), source)
    Err(_) => fail("expected Ok")
  }
}

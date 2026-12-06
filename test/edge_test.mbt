///|
// 非法输入与边界（渐进 1/2）：header 诊断测试，前 4 个。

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

///|
// 第三方模块调用验证：仅使用公开 API，验证库可独立集成。

test "library api parse via public interface" {
  match @cc.parse("feat(api): add endpoint") {
    Ok(c) => {
      assert_eq(c.kind, "feat")
      assert_eq(c.scope, Some("api"))
      assert_eq(@cc.is_breaking(c), false)
    }
    Err(_) => fail("unexpected error")
  }
}

///|
test "library api json via public interface" {
  match @cc.parse("fix: bug") {
    Ok(c) => assert_eq(@cc.to_json_string(c).contains("\"kind\":\"fix\""), true)
    Err(_) => fail("unexpected error")
  }
}

///|
test "library api stringify via public interface" {
  match @cc.parse("feat: add api") {
    Ok(c) => assert_eq(@cc.stringify(c), "feat: add api")
    Err(_) => fail("unexpected error")
  }
}

///|
// L2 规范一致性：Conventional Commits 1.0.0 官方示例（渐进 1/2，前 4 个）。

test "official: feat with description" {
  let r = @cc.parse("feat: add hat wobble")
  match r {
    Ok(c) => {
      assert_eq(c.kind, "feat")
      assert_eq(c.description, "add hat wobble")
      assert_eq(c.breaking, false)
    }
    Err(_) => fail("expected Ok")
  }
}

///|
test "official: fix with scope" {
  let r = @cc.parse("fix(core): correct parser")
  match r {
    Ok(c) => {
      assert_eq(c.kind, "fix")
      assert_eq(c.scope, Some("core"))
      assert_eq(c.description, "correct parser")
    }
    Err(_) => fail("expected Ok")
  }
}

///|
test "official: feat with bang" {
  let r = @cc.parse("feat!: send an email")
  match r {
    Ok(c) => assert_eq(c.breaking, true)
    Err(_) => fail("expected Ok")
  }
}

///|
test "official: feat scope bang" {
  let r = @cc.parse("feat(api)!: send an email")
  match r {
    Ok(c) => {
      assert_eq(c.scope, Some("api"))
      assert_eq(c.breaking, true)
    }
    Err(_) => fail("expected Ok")
  }
}

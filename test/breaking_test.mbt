///|
// 破坏性变更判定：! 与破坏性 footer 两条路径。

test "breaking: bang only" {
  let r = @cc.parse("feat!: drop support for Node 6")
  match r {
    Ok(c) => assert_eq(@cc.is_breaking(c), true)
    Err(_) => fail("expected Ok")
  }
}

///|
test "breaking: footer only" {
  let r = @cc.parse("feat: change api\n\nBREAKING CHANGE: old api removed")
  match r {
    Ok(c) => assert_eq(@cc.is_breaking(c), true)
    Err(_) => fail("expected Ok")
  }
}

///|
test "breaking: BREAKING-CHANGE hyphen" {
  let r = @cc.parse("feat: change api\n\nBREAKING-CHANGE: old api removed")
  match r {
    Ok(c) => assert_eq(@cc.is_breaking(c), true)
    Err(_) => fail("expected Ok")
  }
}

///|
test "breaking: neither" {
  let r = @cc.parse("feat: add api")
  match r {
    Ok(c) => assert_eq(@cc.is_breaking(c), false)
    Err(_) => fail("expected Ok")
  }
}

///|
// 破坏性变更判定：! 与破坏性 footer 两条路径。
// 本文件测试输入均为按规范语法自撰，不复制第三方示例原文。

test "breaking: bang only" {
  let r = @cc.parse("feat!: drop legacy interface")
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

///|
// 语义化版本建议示例测试。

test "semver breaking -> major" {
  match @semver.suggest("feat!: change api") {
    Ok(b) => assert_eq(@semver.bump_to_string(b), "major")
    Err(_) => fail("unexpected error")
  }
}

///|
test "semver breaking footer -> major" {
  match @semver.suggest("fix: change\n\nBREAKING CHANGE: old removed") {
    Ok(b) => assert_eq(@semver.bump_to_string(b), "major")
    Err(_) => fail("unexpected error")
  }
}

///|
test "semver feat -> minor" {
  match @semver.suggest("feat: add api") {
    Ok(b) => assert_eq(@semver.bump_to_string(b), "minor")
    Err(_) => fail("unexpected error")
  }
}

///|
test "semver fix -> patch" {
  match @semver.suggest("fix: bug") {
    Ok(b) => assert_eq(@semver.bump_to_string(b), "patch")
    Err(_) => fail("unexpected error")
  }
}

///|
test "semver other -> none" {
  match @semver.suggest("docs: update readme") {
    Ok(b) => assert_eq(@semver.bump_to_string(b), "none")
    Err(_) => fail("unexpected error")
  }
}

///|
test "semver invalid -> err" {
  match @semver.suggest("bad message") {
    Err(_) => ()
    Ok(_) => fail("expected error")
  }
}

///|
test "semver suggest_all picks highest" {
  let b = @semver.suggest_all(["fix: a", "feat: b", "chore: c"])
  assert_eq(@semver.bump_to_string(b), "minor")
}

///|
test "semver uppercase feat -> minor" {
  match @semver.suggest("FEAT: x") {
    Ok(bump) => assert_eq(@semver.bump_to_string(bump), "minor")
    Err(err) => fail(err)
  }
}

///|
test "semver mixed case fix -> patch" {
  match @semver.suggest("FiX: x") {
    Ok(bump) => assert_eq(@semver.bump_to_string(bump), "patch")
    Err(err) => fail(err)
  }
}

///|
// 阶段三扩充测试：覆盖此前未测的规范边界与新增 API。

// ---------- Footer token 合法性 ----------

test "footer token rejects whitespace" {
  assert_eq(@cc.is_valid_footer_token("Reviewed by"), false)
}

///|
test "footer token accepts hyphen" {
  assert_eq(@cc.is_valid_footer_token("Reviewed-by"), true)
}

///|
test "footer token accepts BREAKING CHANGE exception" {
  assert_eq(@cc.is_valid_footer_token("BREAKING CHANGE"), true)
}

///|
test "footer token rejects empty" {
  assert_eq(@cc.is_valid_footer_token(""), false)
}

// ---------- Body 与 Footer 边界 ----------

///|
test "body colon text not parsed as footer" {
  match @cc.parse("feat: x\n\nThis is a normal body: extra details.") {
    Ok(c) => {
      assert_eq(c.footers.length(), 0)
      match c.body {
        Some(b) => assert_eq(b.contains("This is a normal body: extra"), true)
        None => fail("body lost")
      }
    }
    Err(_) => fail("unexpected error")
  }
}

///|
test "body key value form preserved" {
  match @cc.parse("feat: x\n\nSome key: value here\nAnother key: value there") {
    Ok(c) => {
      assert_eq(c.footers.length(), 0)
      match c.body {
        Some(b) => assert_eq(b.contains("Some key: value here"), true)
        None => fail("body lost")
      }
    }
    Err(_) => fail("unexpected error")
  }
}

///|
test "valid footer after body paragraph" {
  match @cc.parse("feat: x\n\nbody paragraph: with colon\n\nRefs: #1") {
    Ok(c) => {
      assert_eq(c.footers.length(), 1)
      assert_eq(c.footers[0].token, "Refs")
    }
    Err(_) => fail("unexpected error")
  }
}

// ---------- 多行 Footer ----------

///|
test "footer continuation without indent" {
  match @cc.parse("feat: x\n\nRefs: first line\nsecond line") {
    Ok(c) => {
      assert_eq(c.footers.length(), 1)
      assert_eq(c.footers[0].value.contains("second line"), true)
    }
    Err(_) => fail("unexpected error")
  }
}

///|
test "footer value containing colon" {
  match @cc.parse("feat: x\n\nNote: see http://example.com") {
    Ok(c) => {
      assert_eq(c.footers.length(), 1)
      assert_eq(c.footers[0].value.contains("http://example.com"), true)
    }
    Err(_) => fail("unexpected error")
  }
}

///|
test "repeated footer tokens preserved" {
  match @cc.parse("feat: x\n\nRefs: #1\nRefs: #2") {
    Ok(c) => {
      assert_eq(c.footers.length(), 2)
      assert_eq(c.footers[0].value, "#1")
      assert_eq(c.footers[1].value, "#2")
    }
    Err(_) => fail("unexpected error")
  }
}

// ---------- Breaking Change ----------

///|
test "breaking change multi-line description" {
  match @cc.parse("feat: x\n\nBREAKING CHANGE: first line\nsecond line") {
    Ok(c) => {
      assert_eq(c.breaking, true)
      assert_eq(c.footers[0].value.contains("second line"), true)
    }
    Err(_) => fail("unexpected error")
  }
}

///|
test "breaking change in body not detected" {
  match @cc.parse("feat: x\n\nThis mentions BREAKING CHANGE in prose") {
    Ok(c) => assert_eq(c.breaking, false)
    Err(_) => fail("unexpected error")
  }
}

///|
test "both bang and breaking footer" {
  match @cc.parse("feat!: x\n\nBREAKING CHANGE: details") {
    Ok(c) => assert_eq(c.breaking, true)
    Err(_) => fail("unexpected error")
  }
}

// ---------- Header 边界 ----------

///|
// 空 scope 按项目策略接受为 Some("")，与 CONFORMANCE「空 scope」条目一致。
// 原测试名为 "empty scope rejected"（与实际断言相反），且 Err 分支放行，
// 导致接受与拒绝都能通过，无法锁定行为。
test "empty scope accepted as empty string" {
  match @cc.parse("feat(): x") {
    Ok(c) => assert_eq(c.scope, Some(""))
    Err(_) => fail("empty scope should be accepted per project policy")
  }
}

///|
test "CRLF input parsed" {
  match @cc.parse("feat: x\r\n\r\nRefs: #1") {
    Ok(c) => {
      assert_eq(c.kind, "feat")
      assert_eq(c.footers.length(), 1)
    }
    Err(_) => fail("unexpected error")
  }
}

///|
// 回归：MoonBit String::replace 仅替换首个匹配，多段 CRLF 曾导致 body 残留 \r。
test "CRLF multiline no carriage return residue" {
  match
    @cc.parse("feat: x\r\n\r\nbody line\r\n\r\nRefs: #1\r\nReviewed-by: Alice") {
    Ok(c) => {
      match c.body {
        Some(b) => {
          assert_eq(b, "body line")
          assert_eq(b.contains("\r"), false)
        }
        None => fail("body lost")
      }
      assert_eq(c.footers.length(), 2)
      assert_eq(c.footers[0].value, "#1")
      assert_eq(c.footers[1].value, "Alice")
    }
    Err(_) => fail("unexpected error")
  }
}

///|
test "unicode description preserved" {
  match @cc.parse("feat: 增加中文说明") {
    Ok(c) => assert_eq(c.description, "增加中文说明")
    Err(_) => fail("unexpected error")
  }
}

///|
test "custom type accepted" {
  match @cc.parse("custom: do something") {
    Ok(c) => assert_eq(c.kind, "custom")
    Err(_) => fail("unexpected error")
  }
}

// ---------- JSON 控制字符 ----------

///|
test "json escapes null control char" {
  let msg = "feat: a\u{0000}b"
  match @cc.parse(msg) {
    Ok(c) => assert_eq(@cc.to_json_string(c).contains("\\u0000"), true)
    Err(_) => fail("unexpected error")
  }
}

///|
test "json escapes backspace and formfeed" {
  let msg = "feat: a\bb\fc"
  match @cc.parse(msg) {
    Ok(c) => {
      let j = @cc.to_json_string(c)
      assert_eq(j.contains("\\b"), true)
      assert_eq(j.contains("\\f"), true)
    }
    Err(_) => fail("unexpected error")
  }
}

// ---------- 新增便捷 API ----------

///|
test "is_valid true" {
  assert_eq(@cc.is_valid("feat: x"), true)
}

///|
test "is_valid false" {
  assert_eq(@cc.is_valid("bad message"), false)
}

///|
test "breaking description from footer" {
  match @cc.parse("feat: x\n\nBREAKING CHANGE: removed api") {
    Ok(c) => assert_eq(@cc.breaking_description(c), Some("removed api"))
    Err(_) => fail("unexpected error")
  }
}

///|
test "footers_of returns empty" {
  match @cc.parse("feat: x") {
    Ok(c) => assert_eq(@cc.footers_of(c).length(), 0)
    Err(_) => fail("unexpected error")
  }
}

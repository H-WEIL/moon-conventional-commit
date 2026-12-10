///|
// L2 规范一致性：Conventional Commits 1.0.0 官方示例（8 类，含多段 body + 多 footer）。
//
// 第三方来源与署名（CC BY 3.0）：
//   作品：Conventional Commits 1.0.0 Examples
//   作者：Conventional Changelog（GitHub 组织 conventional-commits）
//   来源：https://www.conventionalcommits.org/en/v1.0.0/
//   许可：CC BY 3.0，https://creativecommons.org/licenses/by/3.0/
//   完整署名与许可正文见仓库根目录 THIRD_PARTY_LICENSES.md。
// 改动说明：8 例中 1 例（多段 body + 多 footer）逐字引用规范原文，4 例为规范示例的
// 改写（简化短语或追加 footer），另 3 例（feat 无 scope / fix(core) / revert）为项目按规范
// 语法自撰的测试输入，官网 Examples 章节无对应原文，亦未取自其他第三方文档。逐例来源见
// 仓库根目录 THIRD_PARTY_LICENSES.md。

test "official: feat with description" {
  let r = @cc.parse("feat: add greeting command")
  match r {
    Ok(c) => {
      assert_eq(c.kind, "feat")
      assert_eq(c.description, "add greeting command")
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

///|
test "official: BREAKING CHANGE footer" {
  let r = @cc.parse("feat: allow config\n\nBREAKING CHANGE: config key renamed")
  match r {
    Ok(c) => assert_eq(@cc.is_breaking(c), true)
    Err(_) => fail("expected Ok")
  }
}

///|
test "official: multi-line footer value" {
  let r = @cc.parse("docs: correct spelling\n\nRefs: issue 1\n more details")
  match r {
    Ok(c) => assert_eq(c.footers.length() > 0, true)
    Err(_) => fail("expected Ok")
  }
}

///|
test "official: revert" {
  let r = @cc.parse("revert: feat: old feature")
  match r {
    Ok(c) => assert_eq(c.kind, "revert")
    Err(_) => fail("expected Ok")
  }
}

///|
// 规范原文示例：多段 body + 多个 footer（第 8 类）。
test "official: multi-paragraph body and multiple footers" {
  let msg = "fix: prevent racing of requests\n\nIntroduce a request id and a reference to latest request. Dismiss\nincoming responses other than from latest request.\n\nRemove timeouts which were used to mitigate the racing issue but are\nobsolete now.\n\nReviewed-by: Z\nRefs: #123"
  match @cc.parse(msg) {
    Ok(c) => {
      assert_eq(c.kind, "fix")
      assert_eq(c.footers.length(), 2)
      assert_eq(c.footers[0].token, "Reviewed-by")
      assert_eq(c.footers[0].value, "Z")
      assert_eq(c.footers[1].token, "Refs")
      assert_eq(c.footers[1].value, "#123")
    }
    Err(_) => fail("expected Ok")
  }
}

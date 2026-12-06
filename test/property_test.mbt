///|
// L2 属性测试（quickcheck）。
// 依赖：moon add moonbitlang/core/quickcheck
// 准确 API 前缀是 @quickcheck（不是 @qc），以官方文档为准：
//   @quickcheck.check((x : Int32) => x + 0 == x)
//   @quickcheck.check(prop, count=200, max_size=50, seed=2026)
//
// 若依赖未就绪，下方提供「无依赖降级版」：用确定性用例集替代随机性质测试。
// 两套并存时，先跑降级版保证绿，再逐步启用 quickcheck 版。

///|
// 降级版：固定样本覆盖核心性质，保证零依赖也能跑通。
test "property fallback: valid header has non-empty description" {
  let samples = ["feat: a", "fix(core): b", "docs!: c", "chore(x)!: d"]
  for s in samples {
    match @cc.parse(s) {
      Ok(c) => assert_eq(c.description == "", false)
      Err(_) => fail("expected Ok for \{s}")
    }
  }
}

///|
test "property fallback: breaking iff bang or breaking footer" {
  let samples = [
    ("feat: a", false),
    ("feat!: a", true),
    ("feat: a\n\nBREAKING CHANGE: x", true),
    ("fix(core): b", false),
  ]
  for (s, expected) in samples {
    match @cc.parse(s) {
      Ok(c) => assert_eq(@cc.is_breaking(c), expected)
      Err(_) => fail("expected Ok for \{s}")
    }
  }
}

///|
test "property fallback: roundtrip stable" {
  let samples = ["feat: a", "fix(core): b", "docs!: c"]
  for s in samples {
    match @cc.parse(s) {
      Ok(c) => assert_eq(@cc.stringify(c), s)
      Err(_) => fail("expected Ok for \{s}")
    }
  }
}

///|
// quickcheck 版（启用依赖后取消注释）：
//
// test "property: valid header description non-empty" {
//   @quickcheck.check((s : String) => {
//     let msg = "feat: " + s
//     match @cc.parse(msg) {
//       Ok(c) => c.description == s
//       Err(_) => false
//     }
//   }, count=200, seed=2026)
// }
//
// 注意：check 要求输入类型实现 Arbitrary + Shrink + Debug。
// String 已实现，可直接用；自定义 Commit 需自行 impl，见 v6 方案的风险应对。

///|
fn error_fields(output : Json) -> Map[String, Json] raise {
  guard output is Object(root) && root.get("error") is Some(Object(fields)) else {
    fail("expected an error object")
  }
  fields
}

///|
test "parse json exposes structured diagnostics for each reachable error" {
  let inputs = [
    ("", "EmptyMessage"),
    (": msg", "MissingType"),
    ("feat:x", "MissingColonSpace"),
    ("feat:", "EmptyDescription"),
    ("feat(api: add endpoint", "UnclosedScope"),
  ]
  for input in inputs {
    let (message, error_type) = input
    let result = @cli.dispatch(["parse", "--json", message])
    assert_eq(result.exit_code, 1)
    assert_eq(result.is_error, true)
    let output = @json.parse(result.output)
    let payload = error_fields(output)
    assert_true(payload["type"].equal(Json::string(error_type)))
    if error_type == "EmptyMessage" {
      assert_true(payload["actual"].equal(Json::string("")))
    }
    if error_type == "UnclosedScope" {
      let expected = @json.parse(
        "{\"error\":{\"type\":\"UnclosedScope\",\"line\":1,\"column\":5,\"offset\":4,\"expected\":\")\",\"actual\":\"(api\",\"hint\":\"scope 必须用圆括号闭合，例如：feat(api): add api\"}}",
      )
      assert_true(output.equal(expected))
    }
  }
}

///|
test "json parse distinguishes omitted and explicit empty messages" {
  let missing = @cli.dispatch(["parse", "--json"])
  assert_eq(missing.exit_code, 2)
  assert_true(missing.output.contains("missing message"))
  let empty = @cli.dispatch_with_env(
    ["parse", "--json", "--from-env"],
    Some(""),
  )
  assert_eq(empty.exit_code, 1)
  let payload = error_fields(@json.parse(empty.output))
  assert_true(payload["type"].equal(Json::string("EmptyMessage")))
}

///|
test "environment message beginning with dashes is data" {
  let result = @cli.dispatch_with_env(["lint", "--from-env"], Some("--help"))
  assert_eq(result.exit_code, 1)
  assert_true(result.output.contains("line 1"))
}

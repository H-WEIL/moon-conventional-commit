///|
test "error json strings roundtrip through a standard decoder" {
  let sample = "中文😀\"\\\n\r\t\b\f\u0000\u001f"
  let diagnostic : Diagnostic = {
    line: 2,
    column: 3,
    offset: 7,
    expected: sample,
    actual: sample,
    hint: sample,
  }
  let rendered = error_to_json_string(InvalidFooter(diagnostic))
  guard @json.parse(rendered) is Object(root) &&
    root.get("error") is Some(Object(payload)) else {
    fail("expected an error object")
  }
  for field in ["expected", "actual", "hint"] {
    assert_eq(payload[field].equal(Json::string(sample)), true)
  }
  assert_eq(payload["type"].equal(Json::string("InvalidFooter")), true)
  assert_eq(payload["line"].equal(Json::number(2.0)), true)
  assert_eq(payload["column"].equal(Json::number(3.0)), true)
  assert_eq(payload["offset"].equal(Json::number(7.0)), true)
}

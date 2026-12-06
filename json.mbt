///|
// L3 可裁剪层：JSON 输出。用字符串拼接，零外部依赖。

///|
// 转义 JSON 字符串中的特殊字符。
fn json_escape(s : String) -> String {
  let mut out = ""
  for ch in s {
    match ch {
      '"' => out = out + "\\\""
      '\\' => out = out + "\\\\"
      '\n' => out = out + "\\n"
      '\r' => out = out + "\\r"
      '\t' => out = out + "\\t"
      _ => out = out + ch.to_string()
    }
  }
  out
}

///|
// 输出字段：kind / scope / breaking / description / body / footers。
pub fn to_json_string(c : Commit) -> String {
  let scope = match c.scope {
    Some(s) => "\"" + json_escape(s) + "\""
    None => "null"
  }
  let body = match c.body {
    Some(b) => "\"" + json_escape(b) + "\""
    None => "null"
  }
  let breaking = if c.breaking { "true" } else { "false" }

  let mut footers_json = "["
  let mut first = true
  for f in c.footers {
    if !first {
      footers_json = footers_json + ","
    }
    first = false
    footers_json = footers_json +
      "{\"token\":\"\{json_escape(f.token)}\",\"separator\":\"\{json_escape(f.separator)}\",\"value\":\"\{json_escape(f.value)}\"}"
  }
  footers_json = footers_json + "]"

  "{\"kind\":\"\{json_escape(c.kind)}\",\"scope\":\{scope},\"breaking\":\{breaking},\"description\":\"\{json_escape(c.description)}\",\"body\":\{body},\"footers\":\{footers_json}}"
}

///|
// L3 可裁剪层：JSON 输出。用字符串拼接，零外部依赖。

///|
// 把码点转为 4 位十六进制（JSON \uXXXX 用）。
// 用字符串数组查表，避免 Char 转换 API 的差异。
fn hex4(v : Int32) -> String {
  let table = [
    "0", "1", "2", "3", "4", "5", "6", "7", "8", "9", "a", "b", "c", "d", "e", "f",
  ]
  let i0 = v / 4096 % 16
  let i1 = v / 256 % 16
  let i2 = v / 16 % 16
  let i3 = v % 16
  table[i0] + table[i1] + table[i2] + table[i3]
}

///|
// 转义 JSON 字符串中的特殊字符。
// 覆盖引号、反斜杠、换行、回车、制表符、退格、换页及 U+0000–U+001F 控制字符。
fn json_escape(s : String) -> String {
  let mut out = ""
  for ch in s {
    match ch {
      '"' => out = out + "\\\""
      '\\' => out = out + "\\\\"
      '\n' => out = out + "\\n"
      '\r' => out = out + "\\r"
      '\t' => out = out + "\\t"
      '\b' => out = out + "\\b"
      '\f' => out = out + "\\f"
      _ => {
        let cp = ch.to_int()
        if cp < 32 {
          out = out + "\\u" + hex4(cp)
        } else {
          out = out + ch.to_string()
        }
      }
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

///|
/// 将解析失败序列化为带稳定错误类型、位置和修复提示的 JSON 对象。
pub fn error_to_json_string(error : ParseError) -> String {
  let error_type = match error {
    EmptyMessage(_) => "EmptyMessage"
    MissingType(_) => "MissingType"
    MissingColonSpace(_) => "MissingColonSpace"
    EmptyDescription(_) => "EmptyDescription"
    UnclosedScope(_) => "UnclosedScope"
    InvalidFooter(_) => "InvalidFooter"
  }
  let d = error.diagnostic()
  "{\"error\":{\"type\":\"\{error_type}\",\"line\":\{d.line},\"column\":\{d.column},\"offset\":\{d.offset},\"expected\":\"\{json_escape(d.expected)}\",\"actual\":\"\{json_escape(d.actual)}\",\"hint\":\"\{json_escape(d.hint)}\"}}"
}

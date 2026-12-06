///|
// L1 结构化诊断：错误位置与修复建议集中构造。
// 约定：offset 从 0 计；line 从 1 计；column 从 1 计。

pub fn diag(
  line : Int32,
  column : Int32,
  offset : Int32,
  expected : String,
  actual : String,
  hint : String,
) -> Diagnostic {
  { line, column, offset, expected, actual, hint, }
}

///|
pub fn hint_missing_colon_space() -> String {
  "header 必须使用冒号加空格分隔，例如：feat: add api"
}

///|
pub fn hint_unclosed_scope() -> String {
  "scope 必须用圆括号闭合，例如：feat(api): add api"
}

///|
pub fn hint_empty_description() -> String {
  "冒号后必须填写 description，例如：feat(api): add api"
}

///|
pub fn hint_empty_message() -> String {
  "提交信息不能为空，至少需要一个 header，例如：feat: init"
}

///|
pub fn hint_missing_type() -> String {
  "header 必须以 type 开头，例如：feat: add api"
}

///|
pub fn hint_invalid_footer() -> String {
  "footer 必须使用 ': ' 或 ' #' 分隔，例如：Refs: issue 1"
}

///|
// 构造一个非法 footer 诊断，供上层在严格模式校验 footer 时使用。
pub fn invalid_footer_error(line_text : String, offset : Int32) -> ParseError {
  InvalidFooter(
    diag(
      1,
      offset + 1,
      offset,
      "footer separator",
      line_text,
      hint_invalid_footer(),
    ),
  )
}

///|
// 从 ParseError 中取出诊断，便于 JSON 输出与测试断言。
pub fn ParseError::diagnostic(self : ParseError) -> Diagnostic {
  match self {
    EmptyMessage(d) => d
    MissingType(d) => d
    MissingColonSpace(d) => d
    EmptyDescription(d) => d
    UnclosedScope(d) => d
    InvalidFooter(d) => d
  }
}

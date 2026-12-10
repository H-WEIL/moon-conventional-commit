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
pub fn hint_invalid_type() -> String {
  "type 必须是单个词，不能包含空白或括号，例如：feat(api): add api"
}

///|
pub fn hint_invalid_footer() -> String {
  "footer 必须使用 ': ' 或 ' #' 分隔，例如：Refs: issue 1"
}

///|
pub fn hint_invalid_scope_suffix() -> String {
  "scope 右括号后只允许紧邻的可选 '!'，且必须直接跟冒号，例如：feat(api)!: add api"
}

///|
// 构造一个非法 footer 诊断，供上层在严格模式校验 footer 时使用。
//
// 说明：默认解析路径不产生 `InvalidFooter`。按项目策略，footer 位置出现的非法 token 行
// （含空格、下划线、点号等）被判为普通 body 文本，不视为错误，以保证正文中的
// 「This is a body: text」不被误判。因此本函数与 `InvalidFooter` 变体当前仅供
// 调用方在自定义严格校验中使用，解析器本身不触发。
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

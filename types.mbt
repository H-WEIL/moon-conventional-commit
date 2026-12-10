///|
// 核心数据结构。字段与 v6 方案一致。
// 当前工具链（moonc v1.0.0-rc1）已验证。

pub struct Commit {
  kind : String
  scope : String?
  breaking : Bool
  description : String
  body : String?
  footers : Array[Footer]
}

///|
pub struct Footer {
  token : String
  separator : String
  value : String
}

///|
pub struct Diagnostic {
  line : Int32
  column : Int32
  offset : Int32
  expected : String
  actual : String
  hint : String
}

///|
pub enum ParseError {
  EmptyMessage(Diagnostic)
  MissingType(Diagnostic)
  MissingColonSpace(Diagnostic)
  EmptyDescription(Diagnostic)
  UnclosedScope(Diagnostic)
  InvalidFooter(Diagnostic)
}

///|
// 把诊断渲染成可直接展示给 CI / AI Agent 的文本。
// actual 为空时用 "(empty)" 占位：否则会渲染出 `got .` 这种两个空格夹句点的残缺句子，
// 空消息与 `: x` 这类输入都会命中。
pub fn Diagnostic::render(self : Diagnostic) -> String {
  let actual = if self.actual == "" { "(empty)" } else { self.actual }
  "line \{self.line}, column \{self.column}, offset \{self.offset}: expected \{self.expected}, got \{actual}. \{self.hint}"
}

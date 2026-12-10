///|
// 库入口说明。MoonBit 根目录各 .mbt 同属一个包，pub 控制对外可见性。

///|
// 公开 API（使用者视角；完整 pub 清单以 README「API 一览」与源码为准）：
//   parse(message : String) -> Result[Commit, ParseError]
//   is_valid(message : String) -> Bool           // 便捷校验
//   is_breaking(c : Commit) -> Bool
//   footers_of(c : Commit) -> Array[Footer]      // 便捷访问
//   breaking_description(c : Commit) -> String?  // 仅 footer 来源；`!`-only 时为 None
//   stringify(c : Commit) -> String
//   to_json_string(c : Commit) -> String         // L3
//   ParseError::diagnostic(self) -> Diagnostic   // L1
//   Diagnostic::render(self) -> String           // L1
//
// 解析器当前产生的诊断变体：EmptyMessage / MissingType / MissingColonSpace /
// EmptyDescription / UnclosedScope 共 5 类；InvalidFooter 供调用方严格校验使用，
// 默认解析路径不触发（见 CONFORMANCE「已知限制」）。

///|
// 库入口说明。MoonBit 根目录各 .mbt 同属一个包，pub 控制对外可见性。

///|
// 公开 API：
//   parse(message : String) -> Result[Commit, ParseError]
//   is_breaking(c : Commit) -> Bool
//   stringify(c : Commit) -> String
//   to_json_string(c : Commit) -> String        // L3
//   ParseError::diagnostic(self) -> Diagnostic  // L1
//   Diagnostic::render(self) -> String          // L1

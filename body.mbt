///|
// body：header 之后、footer 之前的内容，空行后多段文本，保留原文。

///|
// 从剩余行中收集 body：跳过首个空行，遇到 footer 段起始行则停止。
// footer 起始行特征：包含 ": " 或 " #" 分隔符，或以空白开头（续行，属于上一个 footer）。
pub fn collect_body(lines : Array[String]) -> String? {
  // 找到第一个空行
  let mut start = -1
  for i = 0; i < lines.length(); i = i + 1 {
    if lines[i].trim() == "" {
      start = i + 1
      break
    }
  }
  if start < 0 {
    return None
  }

  let mut parts : Array[String] = []
  for i = start; i < lines.length(); i = i + 1 {
    let ln = lines[i]
    if ln.trim() == "" {
      // body 段内的空行：保留
      parts.push("")
      continue
    }
    if is_footer_start(ln) {
      break
    }
    parts.push(ln)
  }

  // 去掉尾部空行
  while parts.length() > 0 && parts[parts.length() - 1] == "" {
    parts = parts[:parts.length() - 1].to_owned()
  }
  if parts.length() == 0 {
    return None
  }
  Some(parts.join("\n"))
}

///|
// 判断一行是否为 footer 起始行。
fn is_footer_start(line : String) -> Bool {
  let t = line.trim().to_owned()
  if t == "" {
    return false
  }
  // 以空白开头的行是续行，不是起始行
  if line.length() > 0 && (line[:1] == " " || line[:1] == "\t") {
    return false
  }
  match t.find(": ") {
    Some(_) => true
    None =>
      match t.find(" #") {
        Some(_) => true
        None => false
      }
  }
}

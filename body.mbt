///|
fn find_footer_start(lines : Array[String]) -> Int32 {
  // 宽松模式允许尾注段紧跟标题，也允许它在空行后开始。
  // 正文段落内形似尾注的行仍归入正文。
  let mut at_boundary = true
  for index, line in lines {
    if at_boundary && is_footer_start(line) {
      return index
    }
    at_boundary = line.trim() == ""
  }
  lines.length()
}

///|
fn collect_body_lines(lines : ArrayView[String]) -> String? {
  let mut first = 0
  let mut last = lines.length()
  while first < last && lines[first].trim() == "" {
    first += 1
  }
  while last > first && lines[last - 1].trim() == "" {
    last -= 1
  }
  if first == last {
    return None
  }
  let parts : Array[String] = []
  for index = first; index < last; index = index + 1 {
    let line = lines[index]
    parts.push(if line.trim() == "" { "" } else { line })
  }
  Some(parts.join("\n"))
}

///|
pub fn collect_body(lines : Array[String]) -> String? {
  collect_body_lines(lines[:find_footer_start(lines)])
}

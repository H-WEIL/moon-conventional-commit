// MoonBit 模块清单。
// 格式参考：moon new 生成的 moon.mod；依赖用 import { } 声明。
// 模块名使用 GitHub 账号：H-WEIL

name = "H-WEIL/moon-conventional-commit"

version = "0.1.0"

readme = "README.md"

repository = "https://github.com/H-WEIL/moon-conventional-commit"

license = "Apache-2.0"

keywords = [ "conventional-commits", "parser", "ci", "agent", "diagnostics" ]

preferred_target = "wasm"

description = "Conventional Commits parser with structured diagnostics for CI and AI agents"

// 依赖声明：骨架为零外部依赖（JSON 用字符串拼接，属性测试用确定性用例集）。
// 需要 quickcheck 时运行：moon add moonbitlang/core/quickcheck
// 工具链会在下方写入 import { "moonbitlang/core/quickcheck", } 段。
import {
}

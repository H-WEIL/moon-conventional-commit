# Mooncakes发布与复核

模块 [H-WEIL/moon-conventional-commit](https://mooncakes.io/docs/H-WEIL/moon-conventional-commit) 的版本由 `moon.mod` 声明。0.1.0于2026年12月19日发布，对应[提交c6263a2](https://github.com/H-WEIL/moon-conventional-commit/tree/c6263a234d0c9266ed0c6f1df237beb53d9a9e31)。各版本变更见[更新日志](CHANGELOG.md)，线上可用版本以注册表查询结果为准。

## 检查候选版本

从Git完整检出拟发布的提交，保留LF换行。核对模块版本、CLI的 `--version`、README安装命令和更新日志。仓库根目录下运行以下命令。

```bash
moon version --all
moon check --deny-warn
moon fmt --check
moon test --target all --deny-warn
moon test --target all --release --deny-warn
moon build --target all
moon build --target native
moon run cmd/main -- demo
moon run examples/library-usage
moon run examples/semver/cmd/main
python3 scripts/test-cli-process.py
bash scripts/test-commit-msg.sh
bash scripts/test-lint-pr-commits.sh
moon package --list --frozen
moon package --frozen
```

检查压缩包中的源码、示例、测试、README、LICENSE和THIRD_PARTY_LICENSES.md。逐文件比对Git对象，排除构建产物、编辑器文件和本地配置。记录压缩包SHA-256。

## 发布与安装验证

1. 核对主分支提交和同一提交的CI结果。使用有权发布模块的账号执行 `moon publish --dry-run --frozen`，按需用 `moon login` 登录。
2. 预检通过后，在相同提交上执行 `moon publish --frozen`。保存注册表响应和包校验值。
3. 在空白消费工程中运行以下命令，将版本号与实际发布版本保持一致。

```bash
moon view H-WEIL/moon-conventional-commit@0.1.1 --json
moon add H-WEIL/moon-conventional-commit@0.1.1
moon tree
```

按[README](README.md)导入根包，调用 `parse` 验证作用域。另用正文和尾注、错误坐标及JSON输出的对照用例复测安装结果。核对注册表校验值、安装目录和发布压缩包。

# 维护与发布

## 官网

GitHub Pages 使用 `main` 分支的 `/docs` 目录，保留 `.nojekyll`。只放公开静态资源。修改并推送 `docs/` 后由 GitHub 部署。无需服务器、API 密钥或域名。线上地址：https://ygd-git.github.io/SymbolNotch/ 。

## 发布一个版本

1. 在 `scripts/build-app.sh` 递增 `CFBundleShortVersionString` 和 `CFBundleVersion`，同步文档，在 `.github/release-notes/vX.Y.Z.md` 写入本版更新内容（不含安装步骤）。工作流将同名文件放在草稿最前面，若文件缺失需手动补齐；新版应用会展示正式 Release 的说明。保持 Bundle ID 不变；使用独立的 `DIST_DIR` 验收，避免替换正在运行且已授权的应用。
2. 使用 `export DIST_DIR="$(mktemp -d)"` 指定隔离目录，再执行 `./scripts/build-app.sh && ./scripts/package-dmg.sh`。脚本运行测试、打包并只读挂载 DMG，对比 ZIP 内应用和 Applications 快捷方式，再为两个文件生成 SHA256SUMS。核对签名、隐私、安装、符号速查、开关和划词。不要将个人数据或未授权图片提交给仓库。
3. 将已通过检查的提交合并到 `main`，在该提交打标签。下面以首发为例，不要复用已存在的标签。版本检查只接受正式的 `vX.Y.Z`，DMG 必须在 32 MiB 以内，附件名和清单格式不得变动。

```bash
git tag -a v2.3.0 -m 'SymbolNotch 2.3.0'
git push origin refs/tags/v2.3.0
```

4. [Actions](https://github.com/ygd-git/SymbolNotch/actions) 中的 `Draft macOS release` 只接受 `vX.Y.Z`。macOS 任务先测试、打包、校验版本与架构；独立任务创建带 `SymbolNotch.dmg`、`SymbolNotch.app.zip` 和 `SHA256SUMS` 的 **Release 草稿**。工作流不公开 Release；公开仓库的代码、标签、Actions 日志及临时构建产物不应视为机密。
5. 到 [Releases](https://github.com/ygd-git/SymbolNotch/releases) 补齐变更说明，下载草稿附件核对 SHA-256，确认无误后手动点击 **Publish release**。正式发布前确认 DMG、ZIP 与 SHA256SUMS 三个附件齐全。发布后检查官网 `/releases/latest/download/SymbolNotch.dmg` 和 ZIP 下载，保持附件名称不变。

```bash
gh run list --workflow release.yml
gh release view v2.3.0 --json isDraft,assets,url
```

失败时先核对 Actions 日志、标签和草稿是否已创建。不要为重试而移动已公开标签或覆盖用户已经下载的附件。若版本内容需要更改，使用新版本号。临时签名不是 Developer ID 签名，也不是 Apple 公证。

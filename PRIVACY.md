# 隐私说明 · Privacy

符号岛（SymbolNotch）默认离线。数学符号、SQL 和彩蛋识别都在 Mac 本机完成，无需账号或网络，不使用第三方分析服务。SQL 图解使用内置示例，不连接数据库，也不执行输入的 SQL。

- **复制**：默认开启，检测剪贴板变化后读取普通文本用于本地匹配。跳过标有隐私、瞬时或自动生成类型的内容；不是每个应用都会正确标注敏感文本。不会把剪贴板或选文历史写入文件。
- **划词**：默认关闭。仅当你开启并授权辅助功能时，应用才尝试读取前台应用提供的选中文本。无需模拟复制，不会收集按键；安全输入及可识别的安全文本框会跳过。第三方自绘控件的敏感内容无法保证全部识别。可在系统设置中撤销辅助功能权限。
- **屏幕可见性**：提示卡可能出现在屏幕共享或录屏中。处理敏感资料前请暂停监听。手动点击「复制符号」会按要求写入剪贴板。
- **本地存储**：开关和显示配置使用系统偏好设置。自定义词库和备份、彩蛋包位于 `~/.config/SymbolNotch/`。应用在内存中短时使用命中文本的指纹、规则 ID 和时间戳防止重复。退出应用后这些运行状态不保留。
- **分享**：导出资源包可能包含原始照片及位置等元数据。分享前确认授权并检查元数据，不要将私人资源提交给本项目。卸载前可导出自定义数据，退出后按需移除配置目录中的文件。

## 更新与外部链接

- **检查更新**：自动检查默认关闭。你可以在菜单栏点「检查更新」，或在「设置与符号库 → 关于与反馈」同意开启自动检查。开启后，应用在启动时或运行期间到期时查询 GitHub 最新稳定版和版本说明，每 24 小时最多自动检查一次。可以跳过这个版本或选择 24 小时后提醒；手动检查仍会显示跳过的版本。
- **下载与安装**：应用仅在你点击下载后获取安装包并校验 SHA-256，校验通过后引导你手动安装。应用为临时签名，未经 Apple 公证；升级后可能需要重新授予辅助功能权限。
- **请求内容**：应用仅在你主动检查、下载更新或开启自动检查后按需向 GitHub 发出更新请求。GitHub 及其下载服务可见 IP 地址、请求的资源等必要网络信息。应用不会上传剪贴板、选文、词库、个人标识或彩蛋（含配图）。
- **浏览器与反馈**：访问 GitHub Pages 官网、版本页、下载链接或反馈表单属于单独的浏览器访问，适用 [GitHub 隐私声明](https://docs.github.com/zh/site-policy/privacy-policies/github-general-privacy-statement)。浏览器可能使用已有登录状态。反馈链接只打开表单，应用不会自动提交。你可能需要登录 GitHub，再自行填写并提交。问题、建议和符号申请都会公开，请使用虚构示例，不要提交私人数据，无需截图。

## English

符号岛（SymbolNotch）works offline by default. It matches math symbols, SQL terms and image cards on your Mac without an account or third-party analytics. SQL diagrams use built-in examples. The app never connects to a database or executes SQL.

- **Clipboard and selection:** Clipboard monitoring is on by default. The app skips items marked as private, transient or automatically generated, but not all apps flag sensitive text. Selection monitoring is off by default and requires your consent and Accessibility permission, which you can revoke in System Settings. The app does not simulate copying or log keystrokes. It skips secure input and recognized secure fields, but custom controls may not be recognizable. No clipboard or selection history is written to disk.
- **Visibility and storage:** Cards can appear in screen recordings and screen sharing. Pause monitoring before sharing your screen or handling sensitive data. Manually copying a symbol writes it to the clipboard. Preferences are stored locally; custom dictionaries, backups and image packs are stored in `~/.config/SymbolNotch/`. Short-lived fingerprints of matches, rule IDs and timestamps used to suppress duplicates are discarded on quit.
- **Sharing:** Image cards are off by default. Exported packs may contain original photos and metadata such as location. Check permissions and metadata before sharing. You can export your data before uninstalling and remove local configuration files after quitting.
- **Updates:** Use **检查更新** in the menu bar to request the latest stable release and notes from GitHub. Automatic checks are off by default. If you opt in under **设置与符号库 → 关于与反馈**, the app checks when due at launch or while running, at most once per 24 hours. You can skip a version or request a reminder in 24 hours. Manual checks still show skipped versions.
- **Downloads:** Only after you click to download will the app fetch the package, verify its SHA-256 checksum and guide you through manual installation. Builds are ad-hoc signed and not notarized by Apple. You may need to grant Accessibility permission again after an upgrade.
- **Network requests:** The app contacts GitHub only when you request an update check or download, or opt in to automatic checks. GitHub and its download services can see necessary network information such as your IP address and the requested resource. The app does not upload clipboard contents, selections, dictionaries, personal identifiers or image cards and their images.
- **Browser and feedback:** Visiting the GitHub Pages site, release pages, download links or feedback forms in a browser is separate from in-app requests. The [GitHub Privacy Statement](https://docs.github.com/en/site-policy/privacy-policies/github-general-privacy-statement) applies. Your browser may use an existing session or ask you to sign in. The app only opens the form; you fill it out and submit it yourself. Reports, suggestions and symbol requests are public. Use fictional examples, omit private data and skip screenshots.

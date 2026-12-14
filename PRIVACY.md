# 隐私说明 · Privacy

SymbolNotch 的识别逻辑在 Mac 本机运行，无需账号、网络请求或第三方分析服务。官网由 GitHub Pages 托管，访问官网和下载软件属于访问 GitHub 服务，和应用内文本处理是两件事。

- **复制**：默认开启，检测剪贴板变化后读取普通文本用于本地匹配。跳过标有隐私、瞬时或自动生成类型的内容；不是每个应用都会正确标注敏感文本。不会把剪贴板或选文历史写入文件。
- **划词**：默认关闭。仅当你开启并授权辅助功能时，应用才尝试读取前台应用提供的选中文本。无需模拟复制，不会收集按键；安全输入及可识别的安全文本框会跳过。第三方自绘控件的敏感内容无法保证全部识别。可在系统设置中撤销辅助功能权限。
- **屏幕可见性**：提示卡可能出现在屏幕共享或录屏中。处理敏感资料前请暂停监听。手动点击「复制符号」会按要求写入剪贴板。
- **本地存储**：开关和显示配置使用系统偏好设置。自定义词库和备份、彩蛋包位于 `~/.config/SymbolNotch/`。应用在内存中短时使用命中文本的指纹、规则 ID 和时间戳防止重复。退出应用后这些运行状态不保留。
- **分享**：导出资源包可能包含原始照片及位置等元数据。分享前确认授权并检查元数据，不要将私人资源提交给本项目。卸载前可导出自定义数据，退出后按需移除配置目录中的文件。

The app matches text on-device and does not log clipboard or selection history. Clipboard monitoring is on by default; selection monitoring and image cards are off by default. Accessibility access can be revoked in System Settings. Pause before screen sharing or working with sensitive information. User-created packs can contain original image metadata. The GitHub-hosted website and downloads are separate from the desktop app.

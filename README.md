<img src="docs/icon.png" width="86" alt="SymbolNotch 应用图标">

# SymbolNotch

**划一下，看懂数学符号。** 一个正经的 macOS 办公效率工具。至少默认情况下是。

[官网与交互演示](https://ygd-git.github.io/SymbolNotch/) · [版本下载](https://github.com/ygd-git/SymbolNotch/releases) · [隐私说明](PRIVACY.md) · [English](#english) · [MIT](LICENSE)

复制 `A ∩ B = ∅`，屏幕顶部就会显示交集的图解。你可以在卡片内切换到空集，读完后它会自行淡出。无需切换窗口，也无需注册账号。没有刘海的屏幕同样可用。

[![观看 33 秒演示：复制数学符号，在屏幕顶部查看图解](docs/demo-cover.jpg)](https://ygd-git.github.io/SymbolNotch/#video)

[▶ 看 33 秒演示](https://ygd-git.github.io/SymbolNotch/#video) · [直接播放 MP4（6.7 MiB）](https://ygd-git.github.io/SymbolNotch/symbolnotch-demo.mp4)

## 安装和第一次使用

**[下载 DMG 安装包](https://github.com/ygd-git/SymbolNotch/releases/latest/download/SymbolNotch.dmg)** · [ZIP 备用下载](https://github.com/ygd-git/SymbolNotch/releases/latest/download/SymbolNotch.app.zip) · [SHA256SUMS](https://github.com/ygd-git/SymbolNotch/releases/latest/download/SHA256SUMS)

适用于 macOS 14 及以上的 Apple Silicon Mac。

1. 下载上方的 **`SymbolNotch.dmg`**，打开磁盘映像，将 `SymbolNotch.app` 拖到 `Applications`（应用程序），然后推出磁盘映像。也可下载 `SymbolNotch.app.zip`，解压后将应用移至「应用程序」。两种方式任选一种，无需编译。
2. 从「应用程序」启动 SymbolNotch，点击菜单栏 `∪`，复制 `A ∩ B = ∅` 试用。划词默认关闭，需要辅助功能权限，升级后可能需要重新授权。
3. 此构建为临时签名，未经 Apple 公证。如果仅提示无法验证开发者，请先确认文件来自本仓库并核对 `SHA256SUMS`。确认信任后，尝试打开一次，再到「系统设置 → 隐私与安全性」查找该应用的「仍要打开」选项。若提示文件损坏、存在恶意软件或校验不符，请停止安装。

可选校验：在下载目录运行 `shasum -a 256 SymbolNotch.dmg`，将结果与 `SHA256SUMS` 中同名文件的值对比。使用 ZIP 时将命令中的文件名换为 `SymbolNotch.app.zip`。

## 核心功能

- **两级智能识别**：
  - 单符号精确触发：复制 `∪`、`∈`、`∉`、`⊂`、`⊆`、`∩`、`∅`、`∀`、`∃`、`⇒`、`→`、`⇔`、`≠`、`≤`、`≥`、`≈`、`Σ`、`[a, b]`、`(a, b)`、`[a, b)` 等。
  - 短公式自动拆解（≤ 40 字符、单行）：如 `startTime ∈ D2`、`∀ x ∈ list`、`A ∩ B = ∅`，含多个符号时可在卡片内切换标签逐个查看。
  - 动态区间解析：复制 `[00:00, 24:00)` 等真实区间时，数轴图解直接标出具体端点与实心/空心边界。
- **防打扰与隐私保护**：自动忽略长文本、多行内容、URL、普通代码 ASCII 比较符（如 `!=` / `>=`），并跳过密码管理器隐私剪贴板类型。
- **灵动岛交互**：顶边平贴、不抢占键盘焦点；默认 5 秒自动收起，鼠标悬停即暂停倒计时。有刘海屏自动紧贴物理刘海下沿，无刘海外接屏顶部居中平贴。
- **菜单栏工作台与自定义词库**：点菜单栏 `∪` 图标可搜索全部符号、点击预览、切换时长（3s/5s/8s）、暂停监听，或打开 `~/.config/SymbolNotch/custom-symbols.json` 扩展自定义符号。

## 2.0 设置与符号库

点击菜单栏 `∪` →「设置与符号库」。从左侧分类或搜索查阅 27 个内置词条，右侧可复制、预览和编辑。新增 `⊃ ⊇ ∋ ∌ ∧ ∨ ¬`：集合 A 包含集合 B（允许相等）写 `A ⊇ B`，集合 A 含有单个元素 x 写 `A ∋ x`。

- 新增：填写符号、名称、含义，可另选图解模板、主题色和示例。保存立即生效；修改内置词条会创建自定义版本，移除后恢复内置版本。
- 批量导入：粘贴 Markdown 表格、Excel 复制的制表符分隔内容，或打开 UTF-8 的 CSV、TSV、Markdown、JSON 文件。每批上限 2 MB、3000 项。无表头按「符号、名称、含义、代码示例（可选）」排列。预览时默认跳过已有项，可切换为覆盖；异常项不会写入。支持「填入示例」试用。
- 备份：导出自定义词条和覆盖项为 JSON，可从批量导入恢复。自定义词库路径同 1.0，写入时保留上一份 `.bak`，外部编辑后请点「重载」。
- 通用设置：卡片和文字大小、悬停暂停、停留时长、监听与短公式开关。登录时启动需用户主动开启，建议先把应用移到「应用程序」再启用。

## 构建与运行

需要 macOS、Xcode 16 或更新的 Swift 6 工具链。构建脚本会运行测试，生成 App、图标和 ZIP，并验证临时签名。默认使用本机架构。

```bash
git clone https://github.com/ygd-git/SymbolNotch.git
cd SymbolNotch
./scripts/build-app.sh
open dist/SymbolNotch.app
```

## 2.1 可选彩蛋

菜单栏 `∪` → 设置与符号库 → 彩蛋实验室。新安装及从 2.0 升级时默认关闭，空库不内置任何个人图片。点击「新增彩蛋」设置关键词、配图、文案、背景色和时长，也可以导入其他人分享的彩蛋包。手动预览不需要打开监听或启用彩蛋。2.3 起默认智能匹配，可在「触发保护」中改回精确匹配。多图随机且相邻两次不选同一索引。会议前可在菜单栏单独关闭彩蛋；暂停监听将停止所有自动触发。开启选项会在下次启动时保留。

- 关键词每项最多 10 个，逗号分隔；支持 PNG、JPEG、GIF，每项最多 12 张，单图 8 MB 以内，所有图片合计最多 35 MB，最多 100 项。过大的动图会被拒绝。
- 单独保存在 `~/.config/SymbolNotch/easter-eggs.json`。导入预览默认跳过与已有关键词冲突的整条记录，需确认才保存。导出包含全部配图原始数据及可能的拍摄元数据，不含符号词库、开关或剪贴板历史。仅分享有权分发、已检查隐私的图片。
- 启动参数 `--eggs` 直达彩蛋实验室，`--import-eggs /path/to/pack.json` 打开导入预览，不自动保存或开启。普通启动仍只在菜单栏常驻。

## 2.2 划词与轻提示

「设置与符号库 → 通用设置 → 触发方式」可独立控制复制（默认开）与选中文字（默认关）。总开关暂停两者。开启划词后由本人在 macOS「系统设置 → 隐私与安全性 → 辅助功能」授权 SymbolNotch；授权前仍可用复制。建议先放到固定位置；临时签名的应用更换路径或更新后可能需要重新授权。

- 鼠标选中后松开或双击，支持发送选区变更通知的应用也可键盘选词。默认稳定 300 ms 后读取，另可选 150、500、800 ms。数学符号与短公式仍限单行 40 字；彩蛋另有独立上限。应用不暴露选文、不发送通知或屏蔽辅助功能时，请改用复制；不模拟按键、不写回剪贴板、不记录按键。检测到安全输入或安全文本框时跳过，不能保证识别所有自绘敏感字段。
- 划词和复制共用符号、公式与已开启的彩蛋匹配；同一内容的划词与紧接的复制合并，再次复制符号可重新触发，彩蛋遵循各自冷却。顶卡淡入 250 ms、自动淡出 450 ms，连续内容切换 180 ms。开启悬停暂停时，淡出中移入可恢复，移出至少再停留 1 秒。手动关闭不会因悬停被撤销。

## 2.3 智能匹配、轮播与触发保护

进入「彩蛋实验室 → 触发保护」。可先试输「OpenAI、DeepSeek 和 Claude 到底谁更强？」再点「预览命中」；留空则预览列表前几项。预览不需要开启彩蛋或辅助功能，不占用冷却，不保留试输文本。设置在「保存」后生效，独立于资源包。已有的彩蛋开关会保留，新装仍默认关闭。

- **智能**（默认）：支持中英文混排，英文、数字和下划线内部不拆词。`今天DeepSeek更新了` 可命中，`magic` 不会命中 `AGI`。**包含**允许词内子串，**精确**要求整段文字和关键词或别名一致。均忽略首尾空白和大小写。默认跳过系统识别的网址范围，仍可识别链接外的词。真正的短公式和符号优先于句内彩蛋；精确同名彩蛋保留原有优先级。
- **播放**：按首次出现顺序，同位置长词在前，别名和重复命中只展示一次。多条时每张 3 秒（2–10 秒），最多 5 张（1–8 张），只播一轮。悬停时暂停，点击圆点跳转，移出后从当前页继续。单条沿用该彩蛋自身的时长与通用悬停设置。「减少动态效果」会把横滑替换成淡化。
- **保护**：彩蛋默认限 200 字（40–500 字，含空白）。复制和划词的自动输入另有 8192 字节硬上限；不截断长文进行匹配。只在内存记录时间和规则 ID，已展示的同一彩蛋默认冷却 10 秒（0–120 秒，0 关闭）。
- 默认在 2 秒内观察到第 3 次普通文本复制时，收起自动彩蛋并暂停复制/划词彩蛋 5 秒；持续高频复制会延长静默。次数（2–10）、窗口（1–10 秒）、静默期（1–60 秒）均可调，也可关闭。按剪贴板轮询实际观察到的文本更新计数，极短时间内多次更新可能合并。隐私标记和应用内复制不计数。保护不关闭数学符号速查，不影响手动预览。

## English

SymbolNotch is a native macOS menu bar utility for reading math and logic symbols without leaving your editor. Copy `∈`, `[1, 10)` or `A ∩ B = ∅` to see a short explanation and a diagram at the top of your display. **The app UI and explanations are in Chinese.** A hardware notch is not required.

Requires macOS 14+. [Release builds](https://github.com/ygd-git/SymbolNotch/releases) target Apple Silicon and are ad-hoc signed, not notarized by Apple. [Download the DMG](https://github.com/ygd-git/SymbolNotch/releases/latest/download/SymbolNotch.dmg), open it and drag SymbolNotch to Applications. No compilation is required. The app processes text locally. Selection monitoring (requires Accessibility permission) and custom image cards are opt-in. No personal packs are included. See [Privacy](PRIVACY.md) and [License](LICENSE).

## 贡献与发布

开发时运行 `swift test`；涉及界面请同时验证无刘海屏幕、悬停和「减少动态效果」。提 Issue 时请使用虚构示例，不要附上私人剪贴板或完整个人词库。维护者参见 [发布手册](RELEASING.md)。

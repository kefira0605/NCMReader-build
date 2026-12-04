# NCMReader

一个给 iPhone 用的最小书库壳：从 Cloudreve WebDAV 拉取 `书库索引.html`，用 WKWebView 显示原有的搜索/排序/筛选界面；点“下载”不再跳 Cloudreve 网页，而是由 App 用 WebDAV 直接下载，下载完弹出系统分享面板，可以存到“文件”或分享给 Reeden。

## 当前版本能做什么

- 首次启动填写 Cloudreve WebDAV 地址、用户名、密码、索引路径。
- 启动时只读取本机缓存，不自动联网；要更新书库，点右上角刷新。
- App 从后台回到前台时，如果 WebView 内容被系统回收，会自动重新渲染本机缓存，不会重新下载索引。
- 右上角刷新按钮重新拉取索引，电脑端更新书库后点一下就能看到最新数据。
- 右上角「工具箱」可以从“文件”App 导入 HTML 工具并长期收藏：文件复制进 App 沙盒，列表点一下就打开，不用每次翻文件；支持左滑删除、长按重命名。
- 工具箱里的网页可以正常“导出”：网页的 `<a download>` 和 blob 下载交给 WKDownload 落到「文件 → 我的 iPhone → 书库 → 导出」，写完自动弹分享面板；网页调用 `ncmSave` 桥也能直接写盘。
- 点 HTML 里的“下载”按钮，App 通过 WebDAV 下载原文件。
- 下载前先 HEAD 检查云端是否存在；没上传的书会提示“这本书还没有上传到云盘”，不会打开 404 页面。
- 下载完成后弹出 iOS 分享面板，可保存到“文件”或分享给 Reeden。
- WebDAV 密码存在 Keychain，不写进 UserDefaults。

## 当前版本不做什么

- 不内置阅读器，阅读仍然交给 Reeden。
- 不直接改 Cloudreve 网页登录态，所有请求走 WebDAV Basic Auth。
- 不做后台自动同步；同步由右上角按钮触发。
- 暂不支持 iPad 分屏/多窗口，目标设备是 iPhone。

## 一、把工程推到 GitHub

在 Windows 上解压本目录，进入 `NCMReader` 文件夹：

```powershell
git init
git add .
git commit -m "NCMReader minimal iOS shell"
git branch -M main
git remote add origin https://github.com/<你的用户名>/NCMReader.git
git push -u origin main
```

建议用 public 仓库，GitHub Actions 的 macOS 分钟数免费；仓库里只有代码，不包含书库数据。

如果 `git push` 被 reset，给 git 配代理后再推：

```powershell
git config --global http.proxy http://127.0.0.1:7890
git config --global https.proxy http://127.0.0.1:7890
```

端口按你本地代理实际端口改。

## 二、让 GitHub 出 IPA

推送后打开仓库的 **Actions** 页面：

1. 选择 `Build unsigned IPA`；
2. 点 `Run workflow`，分支选 `main`；
3. 等 macOS runner 跑完；
4. 在本次运行底部下载 artifact：`NCMReader-unsigned-ipa`；
5. 解压得到 `NCMReader-unsigned.ipa`。

工作流做四件事：

```text
xcodegen generate
xcodebuild ... CODE_SIGNING_ALLOWED=NO
Payload/NCMReader.app -> zip -> NCMReader-unsigned.ipa
upload-artifact
```

Linux 云主机和 Windows 都不能直接跑 `xcodebuild`，所以编译必须放在 GitHub 的 macOS runner 上。

## 三、SideStore 安装

1. 把 `NCMReader-unsigned.ipa` 存到 iPhone 的“文件”App；
2. 打开 SideStore，选择从文件安装 IPA；
3. 用你的 Apple ID 自签；
4. 免费账号 7 天有效，到期用 SideStore 刷新续签。

## 四、首次启动配置

App 启动后会进入“连接书库”页面：

| 字段 | 填写 |
|---|---|
| WebDAV 地址 | `https://pan.lansod.cn/dav` |
| 用户名 | 你的 Cloudreve 账号 |
| 密码 | 你的 Cloudreve 密码 |
| 索引路径 | `小说书库/书库索引.html` |

如果 Cloudreve 的 WebDAV 入口不是 `/dav`，只改第一项。保存后回到书库页，点右上角刷新加载索引。

## 五、使用

- **同步**：右上角 `arrow.clockwise`，重新拉取 `书库索引.html`；成功后覆盖本机缓存。
- **工具箱**：点右上角 `square.grid.2x2`，点 `+` 从“文件”导入 `.html`；导入后自动打开一次。以后在列表里点名字就能打开，长按可重命名，左滑删除。
- **导出**：在工具页里点它自己的“导出”，文件会写到 App 的「导出」目录（可在“文件”App 的「我的 iPhone → 书库」里看到），随后弹分享面板可存到“文件”或分享给 Reeden。
- **搜索/排序/筛选**：仍然用 HTML 原来的界面。
- **下载**：点某本书右侧“下载”，App 先 HEAD 检查云端文件，再走 WebDAV 下载；完成后弹分享面板。
- **分享给 Reeden**：在分享面板里选 Reeden，或先“存储到文件”，再从 Reeden 导入。

## 六、已知问题

1. 当前 HTML 仍会给“未上传”的书生成下载按钮；App 会在点击时提示“还没有上传到云盘”，但按钮本身不会消失。要彻底解决，需要改 Windows 端的 `library_index.py` 和 `library_index.html`，保留 `cloud_verified` 标记，只对已验证文件渲染下载按钮。
2. 工具箱里的 HTML 是副本，原文件在“文件”里删掉不影响；但工具自己写的 localStorage 会留在 App 的 WebView 里，清理缓存会丢。
3. GitHub Actions 的 macOS runner 对新账号可能排队很久，甚至十几分钟后取消；这是调度限制，不是编译错误。换时间段重试，或换老一点的 GitHub 账号。
4. 当前只支持 iPhone，`TARGETED_DEVICE_FAMILY = 1`。要支持 iPad，需要补 `UIActivityViewController` 的 popover 适配。
5. HTML 约 20MB，首次拉取和 `loadHTMLString` 会有几秒等待；后续可以改成拉 `书库索引.jsonl.gz` 再原生渲染，但这一版先复用现有 HTML。

## 七、文件结构

```text
NCMReader/
├─ project.yml                         # XcodeGen 工程配置
├─ Sources/
│  ├─ NCMReaderApp.swift               # App 入口
│  ├─ RootView.swift                   # 首次配置 / 书库页切换
│  ├─ AppSettings.swift                # WebDAV 设置
│  ├─ Keychain.swift                   # 密码存 Keychain
│  ├─ WebDAVClient.swift               # 拉索引 / HEAD 检查
│  ├─ IndexCache.swift                 # 本机 HTML 缓存
│  ├─ DownloadManager.swift            # WebDAV 下载 + 分享
│  ├─ LibraryScreen.swift              # 书库主界面
│  ├─ LibraryWebView.swift             # 书库 WKWebView + 下载桥
│  ├─ HTMLViewerView.swift             # 工具 WKWebView：WKDownload + ncmSave 桥
│  ├─ LocalHTMLScreen.swift            # 单个工具的打开页
│  ├─ ToolStore.swift                  # 工具箱数据（沙盒副本 + UserDefaults）
│  ├─ ToolboxScreen.swift              # 工具箱列表
│  ├─ AppFiles.swift                   # 导出/工具目录与文件名去重
│  ├─ SetupView.swift                  # 设置页
│  └─ ShareSheet.swift                 # 系统分享面板
├─ Resources/
│  └─ Assets.xcassets/AppIcon.appiconset
└─ .github/workflows/build-ipa.yml     # macOS 无签名打包
```

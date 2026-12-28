# Yamabiko macOS（313.05-split11 / build 11）

Yamabiko 的 macOS 桌面客户端：SwiftUI 外壳 + split11 Go 核心（arm64）+ 内嵌网页面板。
源码在本目录，发布包为 `Yamabiko-313.05-macOS-arm64.dmg`。

## 目录

| 路径 | 说明 |
| --- | --- |
| `Yamabiko/` | SwiftUI 源码（窗口、核心进程管理、设置、内嵌 WebView 面板） |
| `Yamabiko/Resources/yamabiko` | 预编译的 split11 核心（arm64，构建脚本只做无损 strip，不重新编译） |
| `Yamabiko/Resources/yamabiko-helper`、`run-core.sh`、`yamabiko.example.toml`、`安装说明.txt`、`AppIcon.icns` | 运行时辅助脚本、示例配置、说明、图标 |
| `panel/index.html` | 首页/多路径/节点/分组/规则/日志面板的源码（Go `//go:embed` 单页 HTML） |
| `tools/patch_panel_html.py` | 把 `panel/index.html` 等长嵌入 `yamabiko-panel` 二进制（Go embed 要求固定长度 81,822 字节） |
| `tools/trim_dwarf.py` | 移除 Go 二进制里 `strip(1)` 去不掉的压缩 `__DWARF` 段 |
| `backup/yamabiko-panel-313.05-split11.base` | 原始 `yamabiko-panel` 二进制，用于重新嵌入 HTML |
| `Yamabiko.xcodeproj`、`build-dmg.sh` | Xcode 工程与一键构建脚本 |

## 构建 DMG

需要 macOS arm64、Xcode（含命令行工具）和 Python 3：

```bash
cd macos
bash build-dmg.sh
# 默认输出：~/Desktop/Yamabiko-313.05-macOS-arm64.dmg
# 也可以指定路径：bash build-dmg.sh /path/to/out.dmg
```

脚本会：

1. 用 `tools/patch_panel_html.py` 把 `panel/index.html` 嵌入 `yamabiko-panel`（HTML 必须不超过 81,822 字节，不足补空格，超出会失败）；
2. 在临时目录里 `xcodebuild`（Release，不污染源码树），`strip -x` 主程序、核心与面板；
3. 用 `tools/trim_dwarf.py` 移除核心的 Go 压缩 `__zdebug_*` / `__DWARF` 段；
4. 先签内嵌工具、最后签 app bundle（ad-hoc），校验签名/版本/嵌入 HTML；
5. 在临时目录生成压缩 DMG、挂载校验后原子替换目标文件。

脚本只做 ad-hoc 签名，没有 Developer ID 与公证。首次打开如提示已损坏，可执行：

```bash
xattr -cr /Applications/Yamabiko.app
```

## 面板修改说明

- 面板逻辑在 `panel/index.html`，每 2 秒轮询核心 `/api/status`。
- 多路径卡片：绿条为**累计流量占比**（按各线路累计 `sent+received` 包量分摊全局累计 `bytes_up+bytes_down`，核心没有单线路字节计数），悬停行可看估算累计流量与收/发包数。
- Go 二进制内嵌 HTML 是定长 blob，修改页面时保持总字节数不超过 81,822；`build-dmg.sh` 会在打包时校验嵌入内容与 `panel/index.html` 一致。

## 版本

- 应用版本：`313.05-split11`，build `11`
- 核心：`yamabiko 313.05 (wire protocol 2; go1.27.5 darwin/arm64; fec amx)` split11

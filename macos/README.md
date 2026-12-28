# Yamabiko macOS（313.34-split15 / build 15）

Yamabiko 的 macOS 桌面客户端：SwiftUI 外壳 + yamabiko 313.34 核心（arm64，含本地 socks 分流转发补丁）+ 本地 Go 面板。
源码在本目录，发布包为 `Yamabiko-313.34-macOS-arm64.dmg`。

## 目录

| 路径 | 说明 |
| --- | --- |
| `Yamabiko/` | SwiftUI 源码（窗口、核心进程管理、设置、内嵌 WebView 面板） |
| `Yamabiko/Resources/yamabiko` | yamabiko 313.34 核心（darwin/arm64，官方 v313.34 + `core-patch/` 本地补丁） |
| `core-patch/` | 核心补丁源码：`socksroute.go` + `socksmode.patch`，让本地代理模式按 `route.rules` / `route.direct` / `route.domestic` 分流 |
| `Yamabiko/Resources/yamabiko-helper`、`run-core.sh`、`yamabiko.example.toml`、`安装说明.txt`、`AppIcon.icns` | 运行时辅助脚本、示例配置、说明、图标 |
| `panel/` | `yamabiko-panel` Go 源码 + `index.html` + `rules/groups/*.txt`（v12 规则回退，含王者荣耀国际服） |
| `tools/trim_dwarf.py` | 移除 Go 二进制里 `strip(1)` 去不掉的压缩 `__DWARF` 段 |
| `Yamabiko.xcodeproj`、`build-dmg.sh` | Xcode 工程与一键构建脚本 |

## 313.33 / 313.34 适配

- 核心控制接口：`control = "127.0.0.1:9301"` 时 TCP 仅提供只读状态，完整 API 在配置文件旁的
  unix socket（`yamabiko.sock`；或 `control = "unix:..."` 指定的路径）。面板从 `-config` 推导
  socket 路径，所有操作走 unix socket；核心未运行时面板直接离线读写配置文件（字段模型与
  313.34 `/config/fields` 对齐，写出的 TOML 通过 `yamabiko -check`）。
- Swift 外壳通过面板 `/api/status` 读取状态（兼容嵌套 `stats` 与 offline），停止核心走面板
  `/api/quit` → unix `/quit`。
- 节点/链接：隧道网段固定默认 `10.9.0.0/24`（客户端 `tun-addr 10.9.0.2/24`），节点链接不再逐个写 `ip=`（自定义网段才保留）；解析旧链接兼容 `x-transport=auto` 并映射为 `faketcp-auto`；支持 `look=quic` 无 `sni`（自动选站）；面板添加/订阅/切换/规则/模式/默认 v12
  分组恢复（含王者荣耀国际服、苹果服务默认直连、保留现有策略组选择与自定义规则）。
- 本地代理（SOCKS）模式：313.33/313.34 上游不支持 `nodes` 用于 socks-listen；Swift 外壳会取当前节点
  生成等价的单出口 `yamabiko-socks.toml`（保留密码/transport/look/obfs，策略组规则映射为
  proxy/direct/block，并让控制 socket 与主配置共用 `yamabiko.sock`）。多节点/策略组分流请用 TUN 模式。
- 本地代理分流：上游 313.33/313.34 的 socks 模式忽略 `route.rules`/`route.direct`/`route.domestic`，全部走当前节点；
  `core-patch/` 给 SOCKS5/HTTP 入口加上同一套域名/地址/直连规则判断（block 直接拒绝，direct 直连，
  其余走隧道），TUN 模式不受影响。

## 构建 DMG

需要 macOS arm64、Xcode（含命令行工具）、Go 1.27+ 和 Python 3：

```bash
cd macos
bash build-dmg.sh
# 默认输出：~/Desktop/Yamabiko-313.34-macOS-arm64.dmg
# 也可以指定路径：bash build-dmg.sh /path/to/out.dmg
```

脚本会：

1. 用 Go 从 `panel/` 构建 arm64 `yamabiko-panel`（内嵌 `panel/index.html` 与 v12 规则回退）；
2. 在临时目录里 `xcodebuild`（Release，不污染源码树），`strip -x` 主程序、核心与面板；
3. 用 `tools/trim_dwarf.py` 移除核心的 Go 压缩 `__zdebug_*` / `__DWARF` 段（官方核心已无 DWARF）；
4. 先签内嵌工具、最后签 app bundle（ad-hoc），校验签名/版本/嵌入 HTML；
5. 在临时目录生成压缩 DMG、挂载校验后原子替换目标文件。

脚本只做 ad-hoc 签名，没有 Developer ID 与公证。首次打开如提示已损坏，可执行：

```bash
xattr -cr /Applications/Yamabiko.app
```

## 面板修改说明

- 面板页面在 `panel/index.html`，每 2 秒轮询 `/api/status`；后端在 `panel/main.go`、`panel/fields.go`。
- 多路径卡片：绿条为**累计流量占比**（按各线路累计 `sent+received` 包量分摊全局累计 `bytes_up+bytes_down`，核心没有单线路字节计数），悬停行可看估算累计流量与收/发包数。
- 修改面板后重新运行 `build-dmg.sh` 即可，不再需要定长嵌入补丁。

## 版本

- 应用版本：`313.34-split15`，build `15`
- 核心：`yamabiko 313.34 (wire protocol 2; go1.27.5 darwin/arm64; fec amx)`（313.34 修复自定义路由/直连路由，突发丢包 CPU 更低）
- 面板：`yamabiko-panel 313.34-split15`

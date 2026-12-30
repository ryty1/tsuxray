# Yamabiko Windows（Electron，tsubasa 313.71）

非官方构建（changed core）：UI 按 macOS DMG 面板（暗色）实现，仅支持 tsubasa 隧道节点（不支持 Xray）。

## 使用

解压 `Yamabiko-0.4.6-windows-x64.zip`，双击 `Yamabiko.exe`：

- 默认 **本地代理模式**（`socks-listen 127.0.0.1:1080`），无需管理员权限，在系统/应用里设置 SOCKS5 或 HTTP 代理 `127.0.0.1:1080`。
- 设置页可切换 **TUN 全局模式**：需要以管理员身份运行 `Yamabiko.exe`（右键 → 以管理员身份运行），并确保 `wintun.dll` 与 `yamabiko.exe` 同目录（压缩包已自带）。
- 节点、分组、规则、日志、设置与 macOS 面板一致；节点编辑支持节点名/服务器/端口/密码/传输/look/sni 下拉（自动、29 个 Akamai 站点、自定义）。
- 配置写入 `%APPDATA%\Yamabiko\yamabiko.toml`，日志 `%APPDATA%\Yamabiko\yamabiko.log`。

## 构建

依赖 Node.js 与 Go（Windows 核心交叉编译）：

```bash
cd windows
npm install
# 重新编译 Windows 核心（可选，仓库不提交二进制）
GOOS=windows GOARCH=amd64 CGO_ENABLED=0 go build -trimpath -ldflags "-s -w" -o resources/yamabiko.exe ./cmd/yamabiko
node build-win.js
```

`build-win.js` 用 `@electron/packager` 打包 win32-x64，输出 `dist/Yamabiko-0.4.6-windows-x64.zip`。

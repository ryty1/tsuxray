# TsuXray

> **非官方构建（Unofficial build，核心经过修改 / changed core）**：本项目不是 AFK-in-RL 官方发布。
> macOS（Yamabiko）与 iOS（TsuXray）安装包内的 yamabiko / tsubasa 核心包含本地修改（见 `macos/core-patch/` 与 `ios/core/`）。
> 上游代码按 PolyForm Noncommercial 1.0.0 许可发布（`LICENSE`）并附 `NOTICE`（Required Notice: Copyright 2026 AFK-in-RL）；
> 两个文件已放在 `ios/core/yamabiko/`、`macos/` 源码目录，并随 `Yamabiko-*.dmg` 与 `TsuXray-*.ipa` 安装包一并分发。

支持 tsubasa 隧道与 Xray 核心的 iOS 客户端、Yamabiko macOS 客户端，并提供服务端一键安装脚本。

## iOS 客户端

  源码见 [`ios/`](ios/) 目录，说明见 [`docs/ios.md`](docs/ios.md)。发布包为 `TsuXray-0.4.6-build77.ipa`。

## macOS 客户端（Yamabiko）

  源码见 [`macos/`](macos/) 目录，构建说明见 [`macos/README.md`](macos/README.md)。发布包为 `Yamabiko-313.43-macOS-arm64-unofficial-changed-core.dmg`（非官方构建、核心经过修改；包内及 `macos/` 均含上游 `LICENSE` 与 `NOTICE`）。

## 服务端一键安装

菜单形式参考 [bigcow666/tsuxray](https://github.com/bigcow666/tsuxray) 的服务端一键脚本（s.sh）。详细说明见 [`server/README.md`](server/README.md)。

一键安装项目：tsubasa  服务端（`tsubasa-tun -mode server`）安装/管理脚本。
核心二进制下载官方
[AFK-in-RL/tsubasa](https://github.com/AFK-in-RL/tsubasa) release 并做 sha256 校验。

## 一键安装

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/ryty1/tsuxray/main/server/install.sh)
```

（仓库建好后把上面地址换成自己的；也可以下载本项目后 `sudo bash install.sh`）

## 功能

菜单 / 子命令：`install | update | status | link | password | port | restart | logs | uninstall`

- 安装/更新：官方 release `tsubasa-313.43-linux-{amd64,arm64}.tar.gz` + `SHA256SUMS-313.43` 校验
- 服务端参数：`-gateway -fec -streams -multi -transport auto`（auto = UDP 优先 + faketcp 回退；313.33 起 look 的自动选站/换端口需要 nftables 防火墙与云安全组放行备用 UDP 端口）
- 多端口：监听 `FIRST-LAST` 端口段（最多 64 个，核心原生支持）
- 多 VPS Mesh 组网（菜单 11 / `mesh` 子命令）：创建网络、邀请码加入、成员查看、共享端口/出口、`-out` 指定客户端出口；用法见 `server/README.md`
- look quic 伪装默认开启：`look-name/sni` 可留空，客户端自动从 16 个 HTTP/3 站点选站；也可自定义域名
- 节点链接：与官方 313.33+ `tsubasa-tun -link` 对齐（`transport=faketcp-auto&look=quic` [+可选 `sni`] 或 `obfs=tls` + `fec/cc/streams/hop/hello=browser`），兼容 Yamabiko / TsuXray 导入；隧道网段固定默认 `10.9.0.0/24`（客户端 `10.9.0.2/24`），不在每个节点里写 `ip=`
- systemd（Debian/Ubuntu/CentOS 等）+ Alpine OpenRC 双支持
- 配置存 `/etc/tsubasa-onekey/config.env`（600 权限，含密码勿外泄）

## 注意

- 需 root；云服务器安全组 + 本机防火墙放行所选 UDP/TCP 端口（段）
- 313.43 服务端与 310/312/313 客户端可互通；首次访问站点提前建连/流尾速需两端 313.43+；新特性（QUIC look 自动选站/换端口、hello=browser、控制接口 unix socket）需两端 313.33+；Mesh 需 313.34+ 全成员（建议统一 313.43）
- 指定版本：`TSUBASA_VERSION=313.43 sudo -E bash install.sh install`
- 未在真机 VPS 实测：首次安装后看 `bash install.sh status` 与 `logs`，
  日志应出现 streams 相关字样（`the exit takes streams` 类），再导入链接测连接

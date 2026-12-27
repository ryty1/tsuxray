# tsubasa-onekey

tsubasa 313.05 服务端（`tsubasa-tun -mode server`）一键安装/管理脚本。
菜单形式参考 [bigcow666/tsuxray](https://github.com/bigcow666/tsuxray) 的服务端一键脚本（s.sh）；
核心二进制下载官方 [AFK-in-RL/tsubasa](https://github.com/AFK-in-RL/tsubasa) release 并做 sha256 校验。

## 一键安装

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/ryty1/tsuxray/main/server/install.sh)
```

## 功能

菜单 / 子命令：`install | update | status | link | password | port | restart | logs | config | uninstall`

- 安装/更新：官方 release `tsubasa-313.05-linux-{amd64,arm64}.tar.gz` + `SHA256SUMS-313.05` 校验
  （兼容 `hash  name` / `hash *name` / `hash  ./name` 等格式）
- 更新（菜单 2 / `update`）：先判断是否已安装；未安装转安装流程且只下载一次；
  已安装则保留全部配置、备份旧二进制（`tsubasa-tun.bak.<时间>`）、校验后替换、
  重启并验证 `is-active` + 端口监听，失败自动回滚旧版并以非零状态退出，成功后显示节点链接
- 服务端参数：`-gateway -fec -streams -multi -transport auto`（伪装形态由客户端决定，
  服务端自动识别，不再传 `-obfs`/`-look`，更不传 313 已删的 `-obfs-prefix tls`；
  旧链接里的 `obfs=tls` 无需改）
- 多端口：监听 `FIRST-LAST` 端口段（最多 64 个，核心原生支持）；`-transport auto`
  要求该端口 TCP 也归本服务独占
- look quic 伪装可选；look-name 默认 `www.fastly.com`，不要用
  `www.google.com` / `www.youtube.com` / `www.facebook.com`（部分网络会拦，
  隧道停滞约三分钟；旧配置命中会在更新/保存时自动迁移到 fastly）
- 节点链接字段与 313 客户端一致：
  `x-transport=auto` + `look/sni`（或 `obfs=tls`）+ `fec/cc/streams/hop` + `hello=browser`
  （表示服务端为 313 新版）；`paths` 由客户端全局设置控制，不进链接、脚本不再提问
- 313 新功能默认不启用：`-mesh`（多机组网，需机主签名）与 `-update`（核心自更新）
  脚本都不开启，更新走本脚本菜单 2；`-firewall` 脚本不传参，沿核心默认
  （Linux/nftables 自有表防陌生流量、让 gateway UDP 回包穿过宿主防火墙；
  完全不动宿主防火墙可在服务参数里加 `-firewall=false`）
- systemd（Debian/Ubuntu/CentOS 等）+ Alpine OpenRC 双支持
- 配置存 `/etc/tsubasa-onekey/config.env`（600 权限，含密码勿外泄）

## 注意

- 需 root；云服务器安全组 + 本机防火墙放行所选 UDP/TCP 端口（段）
- 313 与 310/312 客户端可互通；新特性（hello=browser 等）需两端都升 313
- 指定版本：`TSUBASA_VERSION=313.05 sudo -E bash install.sh install`
- 未在真机 VPS 实测：首次安装后看 `bash install.sh status` 与 `logs`，
  日志应出现 streams 相关字样（`the exit takes streams` 类），再导入链接测连接

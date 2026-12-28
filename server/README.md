# tsubasa-onekey

tsubasa 313.33 服务端（`tsubasa-tun -mode server`）一键安装/管理脚本。
菜单形式参考 [bigcow666/tsuxray](https://github.com/bigcow666/tsuxray) 的服务端一键脚本（s.sh）；
核心二进制下载官方 [AFK-in-RL/tsubasa](https://github.com/AFK-in-RL/tsubasa) release 并做 sha256 校验。

## 一键安装

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/ryty1/tsuxray/main/server/install.sh)
```

## 功能

菜单 / 子命令：`install | update | status | link | password | port | restart | logs | config | uninstall`

- 安装/更新：官方 release `tsubasa-313.33-linux-{amd64,arm64}.tar.gz` + `SHA256SUMS-313.33` 校验
  （兼容 `hash  name` / `hash *name` / `hash  ./name` 等格式）
- 更新（菜单 2 / `update`）：先判断是否已安装；未安装转安装流程且只下载一次；
  已安装则保留全部配置、备份旧二进制（`tsubasa-tun.bak.<时间>`）、校验后替换、
  重启并验证 `is-active` + 端口监听，失败自动回滚旧版并以非零状态退出，成功后显示节点链接
- 服务端参数：`-gateway -fec -streams -multi -transport auto`（伪装形态由客户端决定，
  服务端自动识别，不再传 `-obfs`/`-look`，更不传 313 已删的 `-obfs-prefix tls`；
  旧链接里的 `obfs=tls` 无需改）
- 多端口：监听 `FIRST-LAST` 端口段（最多 64 个，核心原生支持）；`-transport auto`
  要求该端口 TCP 也归本服务独占
- look quic 伪装可选（**不填 look 则是 obfs=tls 混淆**）。313.33 起 look-name/sni
  **可留空**：客户端按密码 + 服务器地址从 16 个 HTTP/3 站点里自动选（每条路径各选一个），
  无需在服务端固定域名；脚本新装默认留空、链接不写 `sni=`。也可填自定义 HTTP/3 域名，
  但不要用 `www.google.com` / `www.youtube.com` / `www.facebook.com`（部分网络会拦；
  旧配置命中黑名单会在更新/保存时自动迁移为留空/自动选站）
- 节点链接字段与 313.33 官方 `tsubasa-tun -link` 一致：
  `transport=faketcp-auto`（UDP 优先/faketcp 回退）+ `look=quic`（+ 可选 `sni`；或 `obfs=tls`）
  + `ip=10.9.0.0/24` + `fec/cc/streams/hop` + `hello=browser`（表示服务端为 313 新版）；
  `paths` 由客户端全局设置控制，不进链接、脚本不再提问
- 313.33 QUIC look 自动换站/换端口：域名被网络切断时，客户端 1~3 秒内换到服务器另一个
  端口 + 另一个站点恢复（不再等约三分钟）。服务端需要 Linux + root/CAP_NET_ADMIN + `nft`
  且 `-firewall` 开着（脚本沿核心默认开启，会建 `tsubasa_PORT` 表并把本机空闲端口导到服务，
  在握手应答里把备用端口告诉客户端）；云安全组/运营商侧还需放行这些备用 UDP 端口
  （只放行单一端口时备用端口会被云侧拦下，只能等约三分钟自动恢复）。关掉 `-firewall`
  或旧核心没有备用端口
- 313 新功能默认不启用：`-mesh`（多机组网，需机主签名）与 `-update`（核心自更新）
  脚本都不开启，更新走本脚本菜单 2；`-firewall` 脚本不传参，沿核心默认
  （Linux/nftables 自有表防陌生流量、让 gateway UDP 回包穿过宿主防火墙；
  完全不动宿主防火墙可在服务参数里加 `-firewall=false`，但会失去备用端口）
- `-client-to-client` 脚本不启用；如手动启用，被别的客户端连入的 yamabiko 需在其配置里加
  `let-in = true`（313.33 起），且它需有自己的内网地址
- 313.33 安全修正：`-control 127.0.0.1:PORT` 只剩只读查询（`GET /v1/users|flows`、
  `POST /v1/reload`），完整控制须用 `-control unix:PATH`（脚本不启用 `-control`）；
  陌生人内存上限 8 MB、单客户端模式在 TUN 读不到时退出（systemd `Restart=on-failure` /
  OpenRC `supervise-daemon` 会自动拉起，脚本用 `-multi` 本身也持续运行）
- systemd（Debian/Ubuntu/CentOS 等）+ Alpine OpenRC 双支持
- 配置存 `/etc/tsubasa-onekey/config.env`（600 权限，含密码勿外泄）

## 注意

- 需 root；云服务器安全组 + 本机防火墙放行所选 UDP/TCP 端口（段）；要用 QUIC look
  换端口容错，还需放行服务端自动挑选的备用 UDP 端口
- 313 与 310/312 客户端可互通；新特性（hello=browser、QUIC look 自动选站/换端口等）
  需两端都升 313.33（换端口容错还要求服务端 313.33+ 且防火墙可用；仅 UDP，
  faketcp/TCP 不支持）
- 指定版本：`TSUBASA_VERSION=313.33 sudo -E bash install.sh install`
- 未在真机 VPS 实测：首次安装后看 `bash install.sh status` 与 `logs`，
  日志应出现 streams 相关字样（`the exit takes streams` 类），再导入链接测连接

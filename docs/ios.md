# TsuBasa iOS

TsuBasa 的 iOS 客户端：仅 tsubasa 隧道（已移除 Xray 核心），iOS 15.0+，arm64。
CI 编出来的是**无签名 IPA**，给 TrollStore / 越狱自签安装（未签名包手机不认）。

下载：Releases 里的 `ios-v0.4.6` → `TsuBasa-0.4.7-build112.ipa`（SHA-256 `a42f58c201fd039e37bb75b5cf9041dcdb07f22cfb1a464ef4830184bd95fb15`）。

非官方构建（Unofficial build，changed core）：本项目不是 AFK-in-RL 官方发布，安装包内的 yamabiko / tsubasa 核心包含本地修改；上游 `LICENSE`（PolyForm Noncommercial 1.0.0）与 `NOTICE` 已放在 `ios/core/yamabiko/` 并随 IPA 内的 `LICENSE`、`NOTICE` 分发。应用显示名为 **TsuBasa**（内部 target/bundle 文件名仍保留 `TsuXray` 以兼容升级）。

当前版本 **0.4.7 / build 112**，隧道核心跟上上游 **yamabiko/tsubasa 314.75**（vendored 在 `ios/core/yamabiko` 与 `ios/core/tsubasa`，本地补丁见下）；在线规则 **v13**（2026-12-29 去重）。build 86 起已移除 Xray 核心、libXray、HevSocks5Tunnel 与 Xray 节点 UI/配置，节点类型只有 `tsubasa`，应用显示名改为 **TsuBasa**；build 102 起 AppIcon 改为新蓝橙羽翼 logo（iOS 扁平白底风格，`AppIcon-1024.png`）。

## 0.4.7 / build 112（iOS 26.7 支持 + 毛玻璃 UI）

- 兼容 iOS **15.0–26.7**（arm64，部署目标仍为 iOS 15.0，使用 Xcode 26.4.1 / iPhoneOS 26.4 SDK 构建；已在 iOS 26.4 与 iOS 18.5 模拟器验证 UI）。
- 原生 Liquid Glass 适配：iOS 26+ 顶部出口卡/Mesh 设备图使用 SwiftUI `glassEffect(_:in:)`；旧系统回退 `ultraThinMaterial` + 白色描边/阴影。
- 全局毛玻璃视觉：所有页面铺柔和蓝/青/橙渐变与色晕背景，List/Form 透明化，所有分组卡片、状态行、设置/规则/诊断/组网/导入/节点编辑等 Section 使用半透明毛玻璃行背景（保持原生分组圆角与分隔线）。
- 顶部出口卡独立悬浮玻璃容器（圆角 22）、Mesh 设备图玻璃容器、隧道状态胶囊毛玻璃；保留 iOS 26 原生悬浮 Liquid Glass 标签栏。

## 0.4.7 / build 111（核心同步 314.75）

- 核心 vendored 同步上游 **tsubasa / yamabiko 314.75**：网络切割连接时端口轮换/休息恢复、帮助切割站点一次后不再被持续缠住、短暂断线不误判、服务端发起连接可立即重试、checksum offload 多端口吞吐、长包受限链路吞吐与 CPU 开销优化。
- 保留全部 iOS 本地补丁：`paths` 上限 4、懒加载 lane、`route.default-lane`、wake 统计、`hello=browser` 探测一致、relay 本地稳定性补丁；`gomobile bind` 通过 `-ldflags -X github.com/AFK-in-RL/tsubasa/version.Version=314.75` 注入核心版本，关于页显示 `yamabiko V314.75`。
- 服务端脚本同步 314.75；DMG 版本 314.75-split1 / build 51。

## 0.4.7 / build 110（节点页单行固定高度）

- 节点列表改为单行固定 40pt 高度，去掉上下多余 padding 与隐藏的空占位行，文字垂直居中。
- 勾选图标固定 24×24，右侧延迟/未测速/超时使用固定 66pt 列宽与单行限制，切换选中或延迟数据更新时行高和列位置不弹跳。

## 0.4.7 / build 109（动态图汇聚隧道 + 全局 UI 细节优化）

- 首页动态图改版：多路连线从本机一侧汇聚进入中央「隧道」节点，再发散到出口；蓝色/绿色脉冲穿过隧道往返，不再出现线束交叉；隧道胶囊只显示「隧道 + 状态」，移除图内下方重复的路径数/延迟/丢包文字（这些数据在「实时信息」卡片展示）。
- 设置页移除已失效的「DNS（仅普通节点用）」区块（当前仅 tsubasa 隧道；底层设置字段继续兼容保留）。
- 统一键盘交互：导入节点、节点编辑、设置、组网均支持拖动收起键盘（iOS 16+）与键盘上方「完成」按钮，导入/拉取/保存时自动收起。
- 多路径区块增加说明 footer（右侧为流量占比 | 丢包率，延迟为单路 RTT）。
- 节点页在当前连接不可无感切换时：弹窗取消会恢复原来的选中节点，不再出现选中与实际不一致。

## 0.4.7 / build 108（组网页收起键盘 / 退出编辑）

- 「组网」页的 TextEditor/TextField 编辑状态可正常退出：键盘上方工具栏新增「完成」按钮，点击即 `resignFirstResponder` 收起键盘并释放编辑状态，底部导航栏恢复可点。
- iOS 16+ 支持拖动列表交互式收起键盘（`scrollDismissesKeyboard(.interactively)`）；名称输入框回车/完成键也会收起键盘。
- 点击「刷新 / 刷新 Mesh 状态 / 加入组网 / 创建新网络 / 离开当前网络 / 设为出口」时自动收起键盘，不再停留在编辑状态。

## 0.4.7 / build 107（首页清理：去除测速、分隔线与残留提示）

- 删除首页多余的「测速（下载 10 MB）」按钮及相关代码（`speedTesting` / `speedResult` / `runSpeedTest()` 与下载测速请求）；节点页的节点延迟探测保留。
- 隐藏「断开」按钮下方不和谐的半宽分隔线；状态提示/警告合并为同一无分隔线文本块。
- 切换节点或修改 paths/详细日志触发的强制重启完成后，进度提示（「正在重启隧道切到…」等）自动消失；并新增 15 秒兜底清除，避免异常路径下文字长期残留。

## 0.4.7 / build 105（修正「关于」核心版本显示）

- Go 绑定 `TsubasaVersion()` 只返回核心版本号（如 `314.72`），不再把 `yamabiko ... (wire protocol ...)` 整段构建信息返回给界面。
- iOS 的 `gomobile bind`（CI workflow 与本地构建脚本）通过 `-ldflags "-X github.com/AFK-in-RL/tsubasa/version.Version=314.72"` 注入核心版本；设置页「核心版本」按实际核心版本显示为 **`yamabiko V314.72`**，后续更新核心版本时同步变化。
- 修正 build 104 中出现的 `yamabiko Vyamabiko 314-dev (...)` 重复前缀/调试信息问题。

## 0.4.7 / build 104（启动过渡动画 + 关于页核心版本格式）

- 新增应用启动过渡动画：`SplashAnimation.swift` / `RootView` 包裹主界面；启动时显示白蓝渐变启动页与新 logo（`LaunchLogo` 透明 PNG），按「丝带自左下向右上编织显现 → 高光扫过 + 橙色翼尖辉光 → 轻微呼吸 → 放大淡出」播放，主界面同步淡入上移，总时长约 1.5 秒，不阻塞主界面加载；开启系统「减弱动态效果」时改为短暂停留后直接淡出。
- 设置页「关于」核心版本前加 `V`；当时核心版本原始字符串仍带完整构建信息，后续 build 105 已修正为只显示 `yamabiko V314.72`。

## 0.4.7 / build 102（新图标 / 关于页 / 更新提示 / Mesh 设备连接图）

- **新应用图标**：使用新蓝橙羽翼 logo，iOS 采用扁平风格（纯白底、无阴影/圆角烘焙、1024×1024 不透明 PNG，由系统裁切圆角）。
- **设置 → 关于**：显示「软件版本」（`CFBundleShortVersionString` + build）与「核心版本」（`yamabiko V314.72`）。
- **更新提示**：启动、回前台及手动点击「检查更新」时查询 GitHub Releases；解析最新 `TsuBasa-*-buildN.ipa`，发现更高 build 时弹窗提示并可前往 GitHub Release（同一版本自动提示一次；非 APNs 后台推送，避免频繁请求，自动检查间隔 6 小时）。
- **组网设备连接动态图**：加入 Mesh 后「组网」页显示本机与成员设备连接图，带动态脉冲与「出口」标记，成员更新时随 `/mesh` 刷新。

## 0.4.7 / build 101（动态连接图加入隧道状态）

- 动态连接图中央新增隧道状态徽标：显示隧道图标与连接状态（已连接/连接中/无响应/未连接）。
- 已连接时显示配置路径数、实时延迟与丢包率；连接中/无响应/未连接时显示对应隧道状态。
- 原有本机→出口多路径脉冲动画、出口信息与固定占位多路径列表保持不变。

## 0.4.7 / build 100（多路径固定占位 + 出口标签）

- 多路径行固定占位：序号、状态、延迟与占比/丢包均使用固定宽度并在右侧对齐，数值或「—」占位符长短变化时不再导致进度条和后续列抖动。
- 首页节点出口卡片中动态连接图端点标签与出口信息行标签「节点出口」统一改为「出口」。

## 0.4.7 / build 99（首页布局整理）

- 顶部节点出口卡片移除重复的节点名和连接状态行（节点名与状态保留在下方「切换节点 / 状态」卡片中）。
- 原下方卡片中的实时数据（流量、速率、延迟、估计带宽、丢包）拆分为独立的「实时信息」容器；切换节点、状态、测速、断开/连接与提示保留在原卡片。
- 节点出口动态连接图、出口地区/城市/IP 展示及其他功能不变。

## 0.4.7 / build 98（首页节点出口卡片 + 动态连接图）

- 首页顶部原节点技术详情卡片（隧道地址、伪装 look、FEC、paths 等）改为**节点出口卡片**。
- 从核心 `/status` 的 `where`（`ask-where` 实测）读取当前实际节点的出口信息：出口国家/地区、城市、出口 IP；入口与出口不同时显示「入口 → 出口」。
- 以动态网络连接图展示「本机 → 多路径隧道 → 节点出口」：已连接时按实时流量显示上行/下行脉冲，连接中显示橙色脉冲，断开/无响应时停止动画；遵循系统「减弱动态效果」。
- 顶部仍保留节点名、连接状态与「实际在用节点」提示；无出口数据时显示正在探测/连接后显示的提示。

## 0.4.7 / build 97（修正 443/8443 语义）

- **更正 443/8443 与 `server-ports` 的语义**：443/8443 只是常用 UDP 端口，不是 SNI/look 伪装握手专用端口；上游 `server-ports`（节点链接中的覆盖项为 `ports=`）是独立的客户端 UDP 端口限制，与 look/SNI 无关。
- 客户端配置不再按 look/SNI 自动写入或删除 `server-ports`；iOS 配置生成器已移除自动注入逻辑，节点链接仍使用节点原端口。
- 若服务端链接/配置显式指定端口限制，核心按上游行为使用列出的全部 UDP 端口；未指定时按节点原端口/服务端通告端口使用；faketcp 下使用节点原端口。
- 撤销 build 94–96 的本地核心“仅 443→8443 顺序切换”补丁，恢复上游 314.72 relay 行为（同时使用配置中所有端口）。
- 服务端脚本仍显式监听 443、8443 与原端口，便于只放行常用端口的网络。

## 0.4.7 / build 96（历史记录：其中 443/8443 语义已由 build 97 修正）

- 443/8443 仍是 SNI/look（QUIC/TLS 伪装）握手端口，不是节点原端口；节点链接仍写原端口。
- 本地核心补丁（`ios/core/tsubasa/relay/dialports.go` 等）：将 `server-ports = [443, 8443]` 作为有序候选列表，**默认只使用 443**；443 握手失败后自动切换到 8443，一次只使用一个端口，不再并发探测或同时为两个端口建立路径；关闭 look/SNI 时不写 `server-ports`，直接使用节点原端口。
- 服务端脚本输出默认 `look=quic` 链接，因此仍监听 443、8443 与原端口；VPS 云安全组/本机防火墙放行 443/8443。
- 新增 Go 测试覆盖：默认 443、失败切 8443、工作正常时不向 8443 发包、无 `server-ports` 保持原端口。

## 0.4.7 / build 95（历史记录：其中 443/8443 语义已由 build 97 修正）

- 443/8443 是 SNI/look（QUIC/TLS 伪装）端口，不是节点原端口；节点链接仍写原端口。
- 客户端配置仅在节点/配置开启 look（QUIC/TLS）或填写 sni 时写入 `server-ports = [443, 8443]`；关闭 look/SNI 时不写，不会强制走 443/8443。
- 服务端脚本输出默认 `look=quic` 链接，因此服务端同时监听 443、8443 与原端口；VPS 云安全组/本机防火墙需放行 443/8443。

## 0.4.7 / build 94（历史记录：其中 443/8443 语义已由 build 97 修正）

- 核心 vendored 同步上游 **tsubasa / yamabiko 314.72**；保留 paths 上限、`route.default-lane`、懒加载 lane、wake 统计、`hello=browser` 探测一致、省电等本地补丁。
- 客户端配置自动写入 `server-ports = [443, 8443]`，在服务端 443/8443 间自动选择；节点链接不体现（不写 `ports=`）。
- 服务端脚本同步 314.72，自动监听 443、8443 与原端口；VPS 云安全组/本机防火墙需放行 443/8443。

## 0.4.7 / build 93（多路径只显示配置条数）

- 314.67 核心会在配置的 `paths` 之外再开备用/试探通道（`status.paths` 里 `active=false`）；主页「多路径」改为只展示配置的 paths 条（优先活跃通道，待命通道补齐），不再出现 7、8 条待命。核心内部备用通道仍保留用于容灾/换端口。

## 0.4.7 / build 89（核心 314.67 + Mesh 组网）

- 核心 vendored 同步上游 **tsubasa / yamabiko 314.67**（tsubasa v1.314.3）；本地补丁（paths 上限 4、`route.default-lane`、懒加载 lane、wake 统计、`hello=browser` 探测一致、省电等）全部重放到 314.67。
- 新增「组网」Tab（`App/MeshView.swift`）：通过扩展控制面调用 `GET /mesh`、`POST /mesh/join`、`POST /mesh/new`、`POST /mesh/leave`、`POST /switch?exit=NAME.internal`，支持粘贴服务端邀请码/分享码加入 Mesh、创建网络、离开网络、查看成员/权限/公网地址，并把带 `exit` 权��的成员设为当前出口。
- Mesh 仅在隧道运行（TUN 适配器模式）时可用；成员信息保存在扩展 `Application Support/yamabiko/mesh`，重启隧道仍保持；本地代理 SOCKS 不支持。
- 清理已失效的 Xray 单元测试，`go test ./...` 通过。

## 0.4.6 / build 86（移除 Xray + 改名 TsuBasa）

- 删除 `ios/core/core.go` 中全部 Xray 桥接（StartXray/StopXray/XrayRunning/XrayVersion/SetAssetDir/FreePorts/XrayPing）与 `libxray` 依赖；`ios/project.yml` 移除 `HevSocks5Tunnel.xcframework` 与 `Tunnel/Assets`（geoip/geosite）。
- 删除 `PacketTunnelProvider.swift` 的 Xray 模式分支与 hev 调用，删除 Xray 配置生成器、节点编辑/UI 中的 Xray 字段；链接解析只接受 `tsubasa://`，节点类型只保留 `tsubasa`；移除 Xray 版本行。
- 应用显示名改为 **TsuBasa**，AppIcon 使用 `/Users/serok/Desktop/1.png`（裁切铺满 1024×1024）。

## 0.4.6 / build 87（sni 默认项文案）

- 伪装域名 sni 下拉的默认选项文案从「自动（默认，29 个 Akamai 站点）」简化为「自动」。

## 0.4.6 / build 85（编辑页精简）

- 节点编辑页删除 Copa CC、`hop`、`max-rate`、`via` 输入项（这些不是 314.67 连接必需项；`via` 链接仍可导入保留，但不在编辑页显示）。
- 配置不再写 `[cc]`（314.67 默认关闭 Copa）；保留 `[fec]`、`[streams]`、传输、look 与 sni 下拉。
- 编辑页保留：密码、FEC、Streams、传输（udp/faketcp/faketcp-auto）、伪装 look（quic/tls/关）、伪装域名 sni 下拉（自动/29 个 Akamai 站点/自定义）。

## 0.4.6 / build 83（伪装 sni 可选下拉）

- 节点编辑「伪装域名 (sni)」改为下拉选择：
  - 默认「自动（默认，29 个 Akamai 站点）」= 不写 `sni=`，由 314.67 客户端按密码+服务器自动选站；
  - 内置 29 个 Akamai HTTP/3 站点（与服务端 `relay/sites.go` 同步）；
  - 保留「自定义…」可手填其它 HTTP/3 域名；旧节点已填自定义域名会自动显示为自定义项。
- 选中具体站点时导出/连接会带 `sni=该域名`；自动时不带 `sni=`。服务端无需设置 sni，会自动跟随客户端请求的域名。

## 0.4.6 / build 82（314.67 专用参数清理，不向下兼容）

- 分享/导入链接只保留 314.67 核心实际解析的字段：`transport` / `look` / `sni` / `hello` / `via` / `ip` / `also` + `#名字`；不再输出或导入 `fec/cc/streams/hop/max-rate/obfs` 等应用侧旧参数。
- 严格传输/look 校验：只接受 `transport=udp|faketcp|faketcp-auto` 与对应合法 look（`quic` 配 `udp/faketcp-auto`，`tls` 配 `faketcp`）；移除 `x-transport`、`transport=tcp/auto`、`look=tls(udp)` 等旧别名。
- 固定使用 314.67 `hello=browser`（移除 hello 开关）；移除混淆 `obfs` 开关与 `[obfs]` 配置输出；移除每节点旧 `paths` 字段及其迁移逻辑；移除 google/youtube/facebook SNI 旧映射。
- 设置页伪装说明更新为 314.67 / 29 个 Akamai HTTP/3 站点；`fec/cc/streams/hop/max-rate` 仍在客户端设置里按 314.67 配置项生效，但不进节点链接。
- 其余同 build 81（核心 314.67、`PacketFlow.MemoryLeft`、唤醒不再无条件重启核心）。

## 0.4.6 / build 81（核心 314.67）

- 核心 vendored 同步上游 **tsubasa / yamabiko 314.67**（wire protocol 2，与 310/312/313 客户端互通）：
  - 313.44+ 安全修复（旧服务端可被单数据报/伪造报告停止）；iPhone 内存大幅优化（乱序包缓存/队列按块/限额、多下载并发更快、更少被系统 50MB 限制结束）；新规则引擎（port/tcp/udp/device/country/geosite/lua/ask/tree、多出口 lane 等）；QUIC look 1250 字节上限与 29 个 Akamai 自动站点；`via=`/streams 提速、低丢包握手更快、`faketcp-auto` 被限速数秒切换等。
  - iOS 桥接适配：新增 `PacketFlow.MemoryLeft`（`memory_ios.go` 通过 cgo 调 `os_proc_available_memory()`）；`SetMemoryLimit` 改为 `tsubasa/memory.Keep`；保留全部本地补丁（paths 上限 4、`route.default-lane`、懒加载 lane、wake 统计、`hello=browser` 探测一致、`Tracef` 启动追踪）；规则 v13 去重语义与 314.67 规则引擎兼容。
  - 修复日志里反复出现 adapter/lane 重建：`wake()` 不再对锁屏 >30s 无条件触发核心重启；醒来只巡检，数据面真的全死才重启核心；网络接口切换仍由 pathMonitor 触发刷新。
  - 更新依赖：`github.com/AFK-in-RL/tsubasa v1.314.67`、新增 `github.com/yuin/gopher-lua v1.1.2`（规则 Lua 条件）。

## 0.4.6 / build 80（规则 v13 去重）

- 规则源 v13：13 张分组表从 631 条去重到 **479 条**（详见 `rules/README.md`）：删除组内被父级后缀/同组关键词覆盖的重复项、跨组重复项（Antigravity/YouTube 重复的 `142.250.0.0/15`、荣誉组重复的 `GEOIP,CN` 等），保留有意的更具体覆盖（App 净化拦截 `qq.com/baidu.com` 追踪子域、微软更新直连）。
- 运行时兜底：`RuleParser` / `RuleExpander` 按「同类型同值只保留第一条（从上往下先命中先用）」去重；旧缓存/旧配置里的重复规则不会再出现 Xray 与 yamabiko 判定不一致（Xray 首条命中、yamabiko 同后缀后写覆盖）。
- 连接时仍会自动拉取最新远程规则；也可在规则页手动「下载/更新全部规则」。

## 0.4.6 / build 79（设置调试开关：详细日志）

- 设置页新增「调试」→「详细日志（调试）」开关，默认关闭，**关闭时保持现有简报日志行为不变**。
- 打开后：
  - tsubasa / yamabiko 核心配置写入 `verbose = true`，输出路径试探（`path N ... trial`）、握手、FEC、重连、会话等详细日志；
  - Xray 普通节点的日志级别设为 `debug`；
  - 日志页本地保留上限从 400 行提高到 4000 行，方便一次复制完整链路日志。
- 连接中切换开关会自动重连隧道使配置生效；会增加日志量、磁盘写入和耗电，排查完建议关闭。
- 日志页仍支持左上角「复制」整页日志，直接粘贴给开发者分析。

## 0.4.6 / build 78（日志页复制按钮）

- 日志详情页左上角新增「复制」按钮，复制当前显示的全部日志；其余同 build 77。

## 0.4.6 / build 77（多设备自动隧道地址）

- 服务端 `-multi` 下每个客户端必须有独立 `tun-addr`，但 iOS 之前固定 `10.9.0.2/24`（IPv6 固定 `fd09::2/64`），和 Mac/另一台 iPhone 同时在线会撞地址，导致服务端警告 `two sessions have the address 10.9.0.2`、回包错发、断流/高丢包/路径只剩 1 条。
- iOS 现在为本机自动生成并持久化隧道地址 `10.9.0.64-250/24`（按 `identifierForVendor` 稳定派生），IPv6 同步派生 `fd09::<末段十六进制>/64`；同一台设备重启/重装前保持稳定，多台设备不再默认共用 `10.9.0.2`。
- 节点链接显式写 `ip=` 时仍优先使用（兼容已手动指定地址的节点）；未写 `ip=` 时自动使用本机地址，无需再手动给每台设备配 `ip=`。

## 0.4.6 / build 76（313.43）

- 核心 vendored 同步 **tsubasa / yamabiko 313.43**：
  - 313.42/313.43 修复：nftables 主机上 `-gateway` 防火墙规则反复重装占满 CPU；防火墙清空链后自动恢复规则；`-routes` 下 Linux 客户端本机服务被外网访问的回包问题；Mesh 刚加入时首个连接偶发被切断。
  - 313.43 新增首次访问站点提前建连（`-streams`，需两端 313.43+）：客户端 DNS 未返回时先给站点一个代表地址（`names/stand.go`），服务端同时解析并建连，首访站点快约 1 个 RTT；页面在 60 字节小包后不再被拖慢（流尾速）；`names.at-once = false` 可关闭提前建连；`[gateway]` 支持仅 nft 的 Linux 路由/OpenWrt 部署。
  - 适配 `mobile.TunnelControl` 新返回类型 `*mobile.Answer`（桥接仍输出 `{"status","body"}`），`mobile.Logs()` 改为增量日志；新增 `names/stand.go`、`standpackets.go`、`standin.go` 等 313.43 源码。
  - 保留全部本地补丁：省电静默阈值 1.5s、空闲多路径停止 5s 轮询、paths 上限 4、逐通道接力、懒加载 lane、`route.default-lane`、wake 统计、`hello=browser` 探测一致、`Tracef` 启动追踪；`lanes.go` 的 `StandIns` 处理与 `route.default-lane` 兼容。
- 在线规则保持 build 73：去掉 Antigravity 分组/规则；保留王者荣耀国际服 v12 规则。
- 服务端一键脚本同步 313.43（见 `server/README.md`）。

## 0.4.5 / build 75（节点链接去掉默认 ip=）

- 隧道网段固定默认 `10.9.0.0/24`（客户端默认 `tun-addr 10.9.0.2/24`，对应服务端 `-tun-addr 10.9.0.1/24`）：导入/导出/核心 URI 不再为每个节点写默认 `ip=10.9.0.0/24`，旧节点里存的默认值导出时也忽略；只有自定义网段才保留 `ip=`。
- 服务端一键脚本 `show_link` 同步不再输出 `ip=10.9.0.0/24`；macOS 面板解析旧链接兼容 `x-transport=auto` 并把默认 `ip` 固化为 `10.9.0.0/24`。

## 0.4.5 / build 74（313.34）

- 核心 vendored 同步 313.34：tsubasa 恢复自定义路由/直连路由（修复 313.33 误删服务器路由导致经自定义路由的服务器连不上）、突发丢包处理 CPU 降低约 17%；yamabiko 同步 313.34。保留全部本地补丁（省电静默阈值 1.5s、空闲多路径停止 5s 轮询、paths 上限 4、逐通道接力、懒加载 lane、route.default-lane、wake 统计、hello=browser 探测一致）。
- 在线规则保持 build 73：去掉 Antigravity 分组/规则；保留王者荣耀国际服 v12 规则。
- 服务端一键脚本同步 313.34 并新增多 VPS Mesh 组网（菜单 11 / `mesh` 子命令，详见 `server/README.md`）。

## 0.4.4 / build 73（省电修复 + 去掉 Antigravity）

- 去掉在线分组「Antigravity」：不再下载/展开 `tsuxray-antigravity`，旧设置里的 provider、`RULE-SET` 行和同名策略组升级时自动清理；macOS 面板仍保留该组（仓库规则文件未删）。
- 省电修复（针对 313.33 升级后耗电上升）：
  - 313.33 新增 QUIC look 的 `Unheard` 重拨：2 个问题 300ms 未回就换服务器重连，手机网络抖动时会频繁重握手（PQ 密钥派生 + 新 socket），耗电上升。本地补丁改为持续静默 ≥1.5s 才判定 silent，真断线仍约 3s 内切换。
  - 多路径空闲收敛到 1 条保活后，不再每 5s 轮询 `exploreLoop`；有流量时由 `PathNews` 事件唤醒重新打开通道。

## 0.4.4 / build 72（313.33）

- 核心 vendored 同步 313.33：tsubasa `58b7241`、yamabiko `b1fcffb`；保留本地补丁（路径空闲收敛/relay 替换、probeIdle=15s、wake 统计、懒加载 lane、route.default-lane、paths 上限 4、hello=browser 探测一致）。
- 313.33 服务端链接适配：`look=quic` 可省略 `sni`（客户端自动从 16 个 HTTP/3 站点选站并在被拦时换站/换端口）；导入/导出链接改用官方 `transport=faketcp-auto` 格式并带 `ip=`；旧 google/youtube/facebook 伪装域名自动映射为留空自动选站。
- 设置与规则：在线规则 v12 王者荣耀国际服；支持 `let-in` 等 313.33 新字段透传；导出/导入校验放宽 look 无 sni。
- 服务端一键脚本同步 313.33（见 `server/`）。
（`github.com/xtls/libxray` `v1.261222.0`）。

## 0.4.3 / build 71（在线规则 v12：王者荣耀国际服）

- 新增在线分组「王者荣耀国际服」（`honor-of-kings`）：11 条域名 + 2 条 `IP-CIDR,no-resolve` + `GEOIP,CN,DIRECT`，排在 全球直连 之前；分组页可选节点或直连。旧设置升级自动补 provider 与 `RULE-SET` 行。
- 在线 classical 规则支持行内策略（`DIRECT`/`PROXY`/`REJECT`）覆盖分组策略；`GEOIP,CN,DIRECT` 靠此保持非 HoK 的国内 IP 直连（tsubasa 核心忽略 GEOIP，仍由 `domestic=cn` 兜底）。
- 不加 `GEOIP,SG/HK`：内置 Xray `geoip.dat` 只有 CN/PRIVATE/分类共 22 项，没有 SG/HK 等国家数据，写了会让 Xray 加载规则失败；逐国家 GEOIP 也会误伤该地区全部流量。规则详情见 `rules/README.md`。

## 0.4.3 / build 70（313.05）

- 核心 vendored 同步 313.05 并钉 commit：tsubasa `14fe23b`、yamabiko `ae31ce7`
  （module `v1.313.5` 缺 socket-room 修复，不用）。313 与 310/312 同代互通，
  服务端不升也能连；新特性（浏览器式 hello 双钥匙等）需两端都新。
- 本地补丁全部回放：12 组在线规则（源仍 `ryty1/tsuxray`）、paths 上限 4 硬顶、
  逐通道接力、60s 空闲回收到 1、假活跃替换、`cc=auto` 按丢包、lazy lanes、
  `route.default-lane`、wake 计数。`netstack`/`procmatch` 随上游移到 tsubasa 树。
- 313 适配：不再写 obfs `prefix="tls"`（UDP 以 TLS 记录头开头是指纹，留空按
  线路选；旧链接 `obfs=tls` 只表示混淆开）；QUIC look 的 sni 若是
  www.google.com / www.youtube.com / www.facebook.com，连接时自动换
  www.fastly.com；链接 `hello=browser` 透传（服务端已 313 的标记）；
  `streams.udp` 保持关（出口 ≤312.25 时 QUIC-on-stream 约 1/10 速，节点全升
  313 后再考虑按节点开）。
- 上游 pingmike2 已吸收 PR #8（build 20、规则自托管、去 vendor），本树不整体
  rebase（会丢本地补丁与 ryty1 规则源）；其 Command/CommandReply 字段修复
  本树已有，核对无缺。
- 未真机验证（IPA 由用户跑 build-ipa.sh 后测）。
- 2026-12-28：构建优化（`-trimpath`、仅 arm64、`strip -x`、关闭 dSYM、DerivedData 移出源码树），IPA 约 33.6 MB；首页状态项固定显示不闪动，连接前按配置固定显示待命通道（未连接为灰色），日志改为最新在上倒序。

## 0.4.1 / build 26（312.25）

- yamabiko 与 tsubasa 整树 vendor 到 312.25：312 没有 TCP 通道，`transport=tcp/auto`
  按上游映射走 udp；上游 idle 已重构（Alarm 驱动 tend、rest/KeepOpen、FEC calm），
  build25 的 ack/FEC 定时器与 idle path collapse 不再重复叠加。
- 回放 build25 省电修复：智能巡检（事件驱动+退避、快照只写变化/40s 心跳）、kqueue
  utun 读、probeIdle 15s、keepalive 60s、lazy lanes（30 分钟无流量拆 lane 客户端）、
  IPv6 自动档=direct（按设置执行）、ReleaseMemory 只在足迹 >16MB、paths 上限 8、
  扩展自愈 + On-Demand 流量唤醒、省电模式默认关。wake 计数在 `/status` 的 `wake`。
- 本地补丁（vendored 树内标 `TsuXray local patch`）：tsubasa `link/paths.go`
  probeIdle、`relay/tend.go`+`relay/wakestats.go` wake 计数、`version` 钉 312.25；
  yamabiko `liveclient.go` lazy lanes、`control.go` wake、`tunnel.go` Tracef。
  发 PR 前需说明或剥离。服务端仍按自己的间隔探活，入站唤醒只降一部分。
- 电池/解锁唤醒未真机验证，不要当已修复。

## 0.4.0 加的优化

- `conn-window` 与 `paths` 上限按设备物理内存取档（≥6GB→6M/8 路，≥4GB→3M/4 路，否则 1M/2 路）。
- 心跳里的 `ReleaseMemory` 改成足迹 > 16MB 才做，别长期白耗电。
- 主页加「测速（下载 10 MB）」按钮和「丢包 x%：开 Copa 并重连」提示。
- DNS 缓存沿用已有的：Xray 侧 `serveStale` + `serveExpiredTTL=3600`，
  tsubasa 侧是 yamabiko 的 names 缓存（跨重启保留），没再加一层。

## 与安卓版的结构对应

| 安卓 | iOS |
| --- | --- |
| `TunService` + `libhev-socks5-tunnel.so`（VpnService 的 TUN fd） | 已移除（build 86 起不再使用 HevSocks5Tunnel） |
| `libyamabiko.so`（gojni，`Mobile.startTun(config, fd, protector)`） | `ios/core` 绑的 yamabiko `mobile` 包适配器模式：`StartTunnel(config, stateDir, flow)` 拿到 settings，系统侧 `NEPacketTunnelNetworkSettings` 由 Swift 设 |
| `libxray.so`（子进程） + hev | 已移除（build 86 起不再包含 libXray / Xray 核心） |
| `CoreService`（节点栈切换/重启/保活） | 系统管扩展进程的起停，App 侧 `TunnelManager` 起停 VPN |
| `MainActivity` 的配置生成 `buildRules` / `proxyOutboundJson` / `writeConfig` | `ios/App/ConfigBuilder.swift`（`yamabikoConfig` / `routingRules`） |
| 节点链接解析/导出 | `ios/App/Models.swift`（`LinkCodec`：仅 `tsubasa://`，含 base64 订阅内容） |

## 单 Go 运行时

`ios/core` 是一个 Go module，只 import `github.com/AFK-in-RL/yamabiko/mobile`（以及
vendored `tsubasa`/`yamabiko`），gomobile 编出一个 `TsuxrayCore.xcframework`；
build 86 起已移除 `libxray` 与 `HevSocks5Tunnel.xcframework`，节点类型只剩 `tsubasa`。

## 与上游 yamabiko 官方 iOS 版的差别

- 上游 `AFK-in-RL/yamabiko` 的 `mobile/vpn` 只跑 tsubasa；这里同样只保留 tsubasa（Xray 已移除）。
- 安卓版写的 TOML 里有 `[android]`、`control-token`、`sni` 这些 bigcow666 fork 私有键，
  上游 `configvalidate` 会报 unknown config key。iOS 这边改用上游认的写法：
  `[route] ipv6 / china-direct / rules`、`tcp-sni`，不写 `sni`、不写 `control`。
- 配置里显式写 `mode = "adapter"`，免得 `socks-listen` 之类的残留键把适配器模式误判成代理模式。
- 312 适配器模式里 `transport` 认 `udp` / `faketcp` / `faketcp-auto`，`tcp`/`auto` 映射成 `udp`。
  （之前试过把 `auto` 折成 `faketcp-auto`，iOS 扩展没有原始 socket 权限，**全部节点连不上**，已回滚。）
- 密码密钥派生（Argon2 要 64 MiB）在 App 进程做，`providerConfiguration["keys"]` 交给扩展；
  扩展里只调 `TsuxrayPrimeTsubasaKeys`。扩展内存上限约 50 MB，Go 运行时压到 32 MB。
- 上游没有的东西：节点列表/导入导出/订阅/手动分流规则/DNS 自定义/分组（全部基于 tsubasa 核心）。

## 适配器模式这一路的细节（踩过的坑）

- **IPv6 全兜底**：`PacketTunnelProvider.ipv6Route(in:)` —— 只要 `route.ipv6 != "direct"`，
  就配 `NEIPv6Settings` + `::/0`；没有 v6 段时用占位 `fd79:616d:6162::2`。否则系统侧
  只给 IPv4 路由，v6 就漏出去/直连了。
- **tun-mtu = 1280**（`ConfigBuilder` 与 `settings.mtu` 两处必须一致）。默认的 1380 在
  走 warp 的机器上会碎：warp 网卡 MTU 1400，1380 + WireGuard ~60 = 1440 > 1400，带 DF
  的大包被丢 —— 网页等小请求正常，视频/大文件断流。实测 warp PMTU 1400（1372 通、
  1400 不通）。服务端也要 `-tun-mtu 1280`（已向上游 s.sh 提 PR）。
- **文件保护**：共享目录写文件设 `.completeUntilFirstUserAuthentication`
  （`SharedDirectory.protect`）；别用 `.complete`，锁屏时扩展自己读不到。
- **内存**：`memoryLimitMB = 18`、GOGC 25、`reorder-depth = 64`、`conn-window = 3M`、
  FEC `gen = 8`、并发 8；`TsuxrayReleaseMemory()` 在心跳里定期调（30 秒 / 15 拍）。
- **长连接/重连**：`NWPathMonitor` 连续 90 秒拿不到候选就主动断开重连；`stopTunnel`
  5 秒超时；切节点时验证没落地就强制重启隧道（状态加时间戳，防过期状态）。

## 已知限制（诚实清单）

- **真机已跑通**：TrollStore 与个人证书自签两种装法都装过、能连上节点；Go 核心另有
  本机测试（`ios/core/*_test.go`，真 relay 服务器 + 真 SOCKS 请求）、CI 出 IPA。
- 无签名包只适合 TrollStore / 越狱设备；正常签名的 IPA 需要你自己的开发者证书
  （两个 target 都要 Network Extensions capability，扩展 bundle id 必须是主 App 的 `.tunnel`）。
- `transport=auto` 在 iOS 单节点写法下仍被折叠成 `udp`。
- yamabiko 适配器模式下 `IP-CIDR` 规则只能指 `direct`，`/switch` 对 cidr 需要重启；
  yamabiko 不支持 `geosite` / `geoip`。
- 安卓那套「智能 DNS」「IPv6 改写 v4rewrite」「分应用」、核心热替换、
  WebDAV 备份，iOS 版没做（本地备份也没有）。
- DNS 由 tsubasa/yamabiko 核心 names 缓存与 `route.domestic=cn` 处理；IPv6 默认 block（设置里可改成允许）。
- 「全局直连」模式下不启动 VPN（App 侧直接不连）。

## 本地做什么能验证

Go 核心（本机就能跑，不需要 Mac）：

```bash
cd ios/core
go test ./...                              # 起停 tsubasa 隧道 + SOCKS 请求
```

`validate_test.go` 里的两份配置是**照 Swift 的 `ConfigBuilder` 逐字抄的**，改
`ConfigBuilder` 的输出时请同步改它，否则核心报 unknown key 只能在 CI 里发现。
各 PR 带来的上游测试里读仓库根示例配置的 `TestExampleConfigsValidate` 已删（iOS fork 没有那个文件）。

Swift 侧只能在 CI 编（`macos-15-intel`，`xcodegen` + `xcodebuild CODE_SIGNING_ALLOWED=NO`，
`ldid_macosx_x86_64` 签名），`Frameworks/TsuxrayCore.xcframework` 由 `gomobile bind` 现编；
build 86 起不再嵌入 `HevSocks5Tunnel.xcframework` 与 geoip/geosite 数据。
arm64 的 `macos-15` runner 试过，抢不到机器，退回 intel 档。

## 分组（Clash 策略组）

「分组」页可以建策略组：起个名字、勾几个节点、指定当前用哪个。规则最后一栏写组名即可，
例如 `DOMAIN-SUFFIX,youtube.com,视频` + 组「视频」选节点 A，`DOMAIN-SUFFIX,netflix.com,奈飞`
+ 组「奈飞」选节点 B，就是 Clash 的分组分流（规则从上到下先命中先用）。

- tsubasa 路径：用 yamabiko 的 `nodes = ["tsubasa://…"]` + `active` + `[lanes]`，
  分组就是 lane；每个节点自带密码/传输/混淆，FEC/CC/streams 沿用当前节点，
  且适配器模式下 `IP-CIDR` 规则只能指 `direct`（和之前一样）。
- 组名不存在或组里没选节点时按 `PROXY` 走，主页黄字提示。

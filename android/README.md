# TsuXray Android（tsubasa 313.71，仅 tsubasa 隧道）

非官方构建（changed core）：UI 按 iOS TsuXray IPA 风格实现（移动端底部 4 个 Tab：首页 / 节点 / 分组 / 设置，规则/日志从页面入口进入），仅支持 tsubasa 隧道节点（不支持 Xray）。

- APK：`TsuXray-Android-0.4.6.apk`（debug 签名，arm64-v8a，Android 7.0+）
- 核心：vendored yamabiko 313.71 + `ios/core/yamabiko` 本地补丁，通过 gomobile 生成 `tsuxray-core.aar`（`cc.bgb.tsuxray.mobile`）
- VPN：`VpnService` 创建 tun，读取 IP 包交给 `Mobile.inputPacket`，核心通过 `PacketFlow.writePacket` 写回；`Mobile.tunnelControl("GET","/status")` 读取状态/多路径/流量。
- 节点编辑：节点名/服务器/端口/密码/FEC/Streams/传输/look/sni 下拉（自动、29 个 Akamai 站点、自定义）；导入仅接受 313.71 干净链接；内置 13 张 v13 分流分组（`assets/rules/groups`）。
- 多设备隧道地址：首次启动随机分配 `10.9.0.64-250/24` 并持久化；IPv6 tunnel 模式同步 `fd09::N/64`。

## 构建

需要 JDK 17、Android SDK（platform 34、build-tools 34.0.0）、NDK 26.1、Gradle 8.9、Go 1.27.5 + gomobile/gobind。

```bash
# 1. 生成 AAR（在 ios/core 目录，复用 vendored yamabiko/mobile）
cd ios/core
gomobile bind -target=android/arm64 -androidapi 24 -javapkg cc.bgb.tsuxray \
  -o ../../android/app/libs/tsuxray-core.aar ./yamabiko/mobile
# 2. 编译 APK
cd ../../android
gradle assembleDebug
# 输出 app/build/outputs/apk/debug/app-debug.apk
```

UI 源码在 `shared-ui/`（与 Windows 共用），构建前复制到 `android/app/src/main/assets/ui/`。

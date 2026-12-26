# TsuXray 在线分流规则

按策略组分类（类似 Clash 配置）：

| 分组 | 文件 | 动作 | 条数 |
|---|---|---|---|
| 全球直连 | groups/global-direct.txt | DIRECT | 125 |
| 全球拦截 | groups/global-reject.txt | REJECT | 16 |
| 应用净化 | groups/app-purify.txt | REJECT | 15 |
| 谷歌FCM | groups/google-fcm.txt | 谷歌FCM | 7 |
| 微软服务 | groups/microsoft.txt | 微软服务 | 18 |
| 苹果服务 | groups/apple.txt | 苹果服务 | 9 |
| 电报信息 | groups/telegram.txt | 电报信息 | 22 |
| OpenAI | groups/openai.txt | OpenAI | 8 |
| Antigravity | groups/antigravity.txt | Antigravity | 6 |
| 油管视频 | groups/youtube.txt | 油管视频 | 19 |
| IP检测 | groups/ip-check.txt | IP检测 | 14 |
| 奈飞视频 | groups/netflix.txt | 奈飞视频 | 7 |
| TikTok | groups/tiktok.txt | TikTok | 52 |
| 国外媒体 | groups/foreign-media.txt | 国外媒体 | 37 |
| 节点选择 | groups/node-select.txt | 节点选择 | 105 |
| 漏网之鱼 | MATCH | 漏网之鱼 | 0 |

顺序：全球拦截→应用净化→全球直连→谷歌FCM→微软服务→苹果服务→电报信息→OpenAI→Antigravity→油管视频→IP检测→奈飞视频→TikTok→国外媒体→节点选择→漏网之鱼(MATCH)。
可选节点分组在 App「分组」页选节点（也可直连）；全球直连/拦截/净化固定动作。
旧版 proxy.txt/direct.txt/reject.txt 保留兼容（domain 格式，不含局域网/GEOIP）。
IPA 原内置规则已合并：国内直连后缀 83 条进全球直连（snssdk.com 在 TikTok 组，避免抢匹配）、局域网/保留 CIDR 7 条与 GEOIP,CN 进全球直连（classical 格式）；App 内保留同一名单作离线兜底，在线规则下载成功后不重复写。DNS/IPv6 处理是机制不是规则，仍在 App 内。来源：blackmatrix7/ios_rule_script、Loyalsoldier/clash-rules、ACL4SSR、SynlenceLab/SynlenceRule 公开规则精选。

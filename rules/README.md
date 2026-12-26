# TsuXray 在线分流规则

IPA 连接前自动拉取 proxy/direct/reject，失败用本地缓存，不阻断连接。rules.json 为索引。

## 文件与条数 (2026-12-26)
- `proxy.txt` — 245 条，domain 行为。分类：YouTube、Telegram、TikTok、Google、AI (OpenAI/Claude/Gemini 等)、GitHub/开发、Microsoft、社交、流媒体、其他常用。
- `direct.txt` — 84 条，domain 行为。国内直连：`.cn`、腾讯/微信、阿里/淘宝/支付宝、百度、京东/拼多多/美团/滴滴、B站/抖音/小红书/快手/爱奇艺等、微博/知乎/网易、Apple 与微软国内 CDN。
- `reject.txt` — 16 条，classical 行为。广告/追踪域名。

## 格式
- proxy/direct：`+.example.com` = 后缀匹配（含子域名）；裸域名 = 精确匹配；`#` 开头为注释（IPA 解析时跳过）。
- reject：`DOMAIN-SUFFIX,域名` / `DOMAIN-KEYWORD,关键词`。
- IPA 默认顺序：REJECT → DIRECT → PROXY → MATCH,PROXY（直连优先于代理，如微软国内 CDN 直连、其余 microsoft.com 走代理）。
- 单 provider 上限 8000 条、总上限 20000 条（IPA RuleExpander），当前远低于上限，避免扩展内存压力；因此只精选核心域名，未整表复制上游数千条 ccTLD 变体。

## 来源 (公开规则，精选整理)
- blackmatrix7/ios_rule_script — YouTube / Telegram / TikTok / GitHub / Google / OpenAI / Claude / Gemini 的 Clash 规则：https://github.com/blackmatrix7/ios_rule_script
- Loyalsoldier/clash-rules — proxy/direct/reject 分工参考：https://github.com/Loyalsoldier/clash-rules
- ACL4SSR/ACL4SSR — 分流分类参考：https://github.com/ACL4SSR/ACL4SSR

注：Telegram 的 IP-CIDR 段（如 149.154.160.0/20、91.108.0.0/16）未放入 domain 行为的 proxy.txt（会被解析器跳过）；如需 IP 直连/代理，需 IPA 增加 ipcidr/classical provider 后再加文件。

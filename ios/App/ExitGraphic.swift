import SwiftUI

/// 核心 `/status` 里 `where` 的单个出口信息（ask-where）。
struct ExitWhere: Equatable {
    var inCode: String = ""
    var outCode: String = ""
    var city: String = ""
    var address: String = ""
    var behindMs: Int = 0

    var regionCode: String {
        let out = outCode.trimmingCharacters(in: .whitespaces).uppercased()
        if !out.isEmpty { return out }
        return inCode.trimmingCharacters(in: .whitespaces).uppercased()
    }
    var flag: String { ExitFormat.flag(regionCode) }
    var countryName: String { ExitFormat.countryName(regionCode) }
    var cityName: String { ExitFormat.cityName(city) }
}

enum ExitFormat {
    /// 国家/地区代码转旗帜 emoji。
    static func flag(_ code: String) -> String {
        let cc = code.trimmingCharacters(in: .whitespaces).uppercased()
        guard cc.count == 2 else { return "🌐" }
        let base: UInt32 = 0x1F1E6
        var out = ""
        for u in cc.unicodeScalars {
            guard u.value >= 65, u.value <= 90,
                  let scalar = UnicodeScalar(base + u.value - 65) else { return "🌐" }
            out.unicodeScalars.append(scalar)
        }
        return out
    }

    static func countryName(_ code: String) -> String {
        let cc = code.trimmingCharacters(in: .whitespaces).uppercased()
        guard cc.count == 2 else { return cc }
        let locale = Locale(identifier: "zh_Hans_CN")
        if let name = locale.localizedString(forRegionCode: cc), !name.isEmpty { return name }
        return cc
    }

    /// 核心的 city 是机场三字码；常见的翻成中文城市名，不认识的保留原码。
    static func cityName(_ code: String) -> String {
        let c = code.trimmingCharacters(in: .whitespaces).uppercased()
        if c.isEmpty { return "" }
        return cityNames[c] ?? c
    }

    private static let cityNames: [String: String] = [
        "SJC": "圣何塞", "SFO": "旧金山", "LAX": "洛杉矶", "SEA": "西雅图",
        "JFK": "纽约", "EWR": "纽约", "ORD": "芝加哥", "DFW": "达拉斯",
        "IAD": "华盛顿", "ATL": "亚特兰大", "BOS": "波士顿", "MIA": "迈阿密",
        "DEN": "丹佛", "PHX": "凤凰城", "LAS": "拉斯维加斯",
        "YYZ": "多伦多", "YVR": "温哥华", "YUL": "蒙特利尔",
        "MEX": "墨西哥城", "GRU": "圣保罗", "EZE": "布宜诺斯艾利斯",
        "LHR": "伦敦", "LGW": "伦敦", "MAN": "曼彻斯特", "DUB": "都柏林",
        "CDG": "巴黎", "ORY": "巴黎", "FRA": "法兰克福", "MUC": "慕尼黑",
        "BER": "柏林", "DUS": "杜塞尔多夫", "AMS": "阿姆斯特丹", "BRU": "布鲁塞尔",
        "ZRH": "苏黎世", "GVA": "日内瓦", "VIE": "维也纳", "PRG": "布拉格",
        "WAW": "华沙", "BUD": "布达佩斯", "ARN": "斯德哥尔摩", "OSL": "奥斯陆",
        "CPH": "哥本哈根", "HEL": "赫尔辛基", "MAD": "马德里", "BCN": "巴塞罗那",
        "LIS": "里斯本", "FCO": "罗马", "MXP": "米兰", "IST": "伊斯坦布尔",
        "SVO": "莫斯科", "DXB": "迪拜", "DOH": "多哈", "TLV": "特拉维夫",
        "CAI": "开罗", "JNB": "约翰内斯堡", "BOM": "孟买", "DEL": "德里",
        "BLR": "班加罗尔", "SIN": "新加坡", "KUL": "吉隆坡", "BKK": "曼谷",
        "HKG": "香港", "TPE": "台北", "NRT": "东京", "HND": "东京",
        "KIX": "大阪", "ICN": "首尔", "PVG": "上海", "PEK": "北京",
        "CAN": "广州", "SZX": "深圳", "SYD": "悉尼", "MEL": "墨尔本",
        "BNE": "布里斯班", "PER": "珀斯", "AKL": "奥克兰",
    ]
}

enum ConnectionPhase {
    case disconnected
    case connecting
    case connected
    case stale

    var endpointTint: Color {
        switch self {
        case .connected: return .green
        case .connecting: return .orange
        case .stale: return .red
        case .disconnected: return .secondary
        }
    }

    var lineColor: Color {
        switch self {
        case .connected: return .accentColor
        case .connecting: return .orange
        case .stale: return .red
        case .disconnected: return .secondary
        }
    }

    var badgeText: String? {
        switch self {
        case .connected: return "已连接"
        case .connecting: return "连接中"
        case .stale: return "无响应"
        case .disconnected: return nil
        }
    }
}

/// 本机 → 加密隧道（多路）→ 节点出口 的动态连接图。
struct NodeExitGraphic: View {
    let phase: ConnectionPhase
    let paths: Int
    let load: Double
    let flag: String?
    let hasExit: Bool
    let rttMs: Double
    let lossPct: Double

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var moving: Bool { phase == .connected || phase == .connecting }
    private var paused: Bool { reduceMotion || !moving }

    var body: some View {
        ZStack(alignment: .top) {
            TimelineView(.animation(minimumInterval: 1.0 / 24.0, paused: paused)) { timeline in
                Canvas { context, size in
                    draw(&context, size: size,
                         time: timeline.date.timeIntervalSinceReferenceDate)
                }
            }
            HStack(alignment: .top) {
                endpoint("本机", tint: phase == .disconnected ? .secondary : .accentColor) {
                    Image(systemName: "iphone")
                        .font(.system(size: 17, weight: .semibold))
                }
                Spacer()
                endpoint("出口", tint: phase.endpointTint) {
                    if let flag {
                        Text(flag).font(.system(size: 21))
                    } else {
                        Image(systemName: "globe.americas.fill")
                            .font(.system(size: 18, weight: .semibold))
                    }
                }
            }
            .padding(.horizontal, 6)
            .padding(.top, 16)
            VStack {
                Spacer(minLength: 0)
                tunnelBadge
            }
            .frame(maxWidth: .infinity)
            .padding(.bottom, 6)
        }
        .frame(height: 96)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(LinearGradient(
                    colors: [Color.accentColor.opacity(0.07),
                             phase.endpointTint.opacity(modifiedOpacity)],
                    startPoint: .topLeading, endPoint: .bottomTrailing))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.06), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
    }

    private var modifiedOpacity: Double {
        phase == .disconnected ? 0.02 : 0.07
    }

    private var tunnelStatusText: String {
        switch phase {
        case .connected: return "已连接"
        case .connecting: return "连接中"
        case .stale: return "无响应"
        case .disconnected: return "未连接"
        }
    }

    private var tunnelDetailText: String {
        let count = max(1, paths)
        switch phase {
        case .connected:
            let rtt = rttMs > 0 ? String(format: "%.0f ms", rttMs) : "— ms"
            return "\(count) 路 · \(rtt) · 丢包 \(String(format: "%.1f%%", lossPct))"
        case .connecting: return "\(count) 路 · 正在建立隧道"
        case .stale: return "\(count) 路 · 状态无响应"
        case .disconnected: return "\(count) 路 · 未连接"
        }
    }

    /// 动态连接图中央的隧道状态：连接状态 + 路径数/延迟/丢包。
    private var tunnelBadge: some View {
        VStack(spacing: 2) {
            HStack(spacing: 4) {
                Image(systemName: "lock.shield.fill")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundColor(phase == .disconnected ? .secondary : phase.endpointTint)
                Text("隧道")
                    .font(.caption2.weight(.semibold))
                Text(tunnelStatusText)
                    .font(.caption2.weight(.medium))
                    .foregroundColor(phase.endpointTint)
            }
            Text(tunnelDetailText)
                .font(.system(size: 10, weight: .medium, design: .monospaced))
                .foregroundColor(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 4)
        .frame(width: 168)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Color(.systemBackground).opacity(0.94))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(phase.endpointTint.opacity(0.22), lineWidth: 0.8)
        )
    }

    private var accessibilityText: String {
        let tunnel = "隧道\(tunnelStatusText)，\(tunnelDetailText)"
        switch phase {
        case .connected: return hasExit ? "本机通过隧道连接到出口，\(tunnel)"
            : "本机已连接，正在探测出口，\(tunnel)"
        case .connecting: return "本机正在连接出口，\(tunnel)"
        case .stale: return "本机未连接，\(tunnel)"
        case .disconnected: return "本机未连接，\(tunnel)"
        }
    }

    private func endpoint<Icon: View>(_ label: String, tint: Color,
                                      @ViewBuilder icon: () -> Icon) -> some View {
        VStack(spacing: 5) {
            ZStack {
                Circle().fill(tint.opacity(0.15)).frame(width: 38, height: 38)
                icon().foregroundColor(tint)
            }
            Text(label)
                .font(.caption2.weight(.medium))
                .foregroundColor(.secondary)
                .fixedSize()
        }
    }

    private func draw(_ context: inout GraphicsContext, size: CGSize, time: Double) {
        let midY: CGFloat = 35 // HStack top 16 + 38/2
        let startX: CGFloat = 25
        let endX = max(startX + 20, size.width - 25)
        let span = endX - startX
        let count = max(1, min(4, paths))
        let lineColor = phase.lineColor

        let dash: [CGFloat]
        switch phase {
        case .disconnected: dash = [4, 5]
        case .stale: dash = [4, 4]
        default: dash = []
        }
        let style = StrokeStyle(lineWidth: 1.4, lineCap: .round, dash: dash)
        let baseOpacity: Double = phase == .disconnected ? 0.20 : 0.28

        let speed: Double
        switch phase {
        case .connected: speed = 0.55 + max(0, min(1, load)) * 0.95
        case .connecting: speed = 0.32
        case .disconnected, .stale: speed = 0
        }

        let upColor: Color = phase == .connected
            ? Color(red: 0.12, green: 0.52, blue: 0.98)
            : Color(red: 1.0, green: 0.58, blue: 0.12)
        let downColor: Color = phase == .connected
            ? Color(red: 0.10, green: 0.72, blue: 0.45)
            : Color(red: 1.0, green: 0.68, blue: 0.25)

        for i in 0..<count {
            let frac = count == 1 ? 0.0 : Double(i) / Double(count - 1) - 0.5
            let bend = CGFloat(frac) * 28
            let p0 = CGPoint(x: startX, y: midY)
            let p3 = CGPoint(x: endX, y: midY)
            let c1 = CGPoint(x: startX + span * 0.34, y: midY + bend)
            let c2 = CGPoint(x: startX + span * 0.66, y: midY - bend)
            var path = Path()
            path.move(to: p0)
            path.addCurve(to: p3, control1: c1, control2: c2)
            context.stroke(path, with: .color(lineColor.opacity(baseOpacity)), style: style)

            guard speed > 0 else { continue }
            let upT = (time * speed + Double(i) * 0.29).truncatingRemainder(dividingBy: 1.0)
            let downT = 1.0 - ((time * speed * 0.82 + Double(i) * 0.31 + 0.37)
                .truncatingRemainder(dividingBy: 1.0))
            let upPoint = point(p0, c1, c2, p3, t: CGFloat(upT))
            let downPoint = point(p0, c1, c2, p3, t: CGFloat(downT))
            drawPulse(&context, at: upPoint, color: upColor)
            drawPulse(&context, at: downPoint, color: downColor)
        }
    }

    private func point(_ p0: CGPoint, _ c1: CGPoint, _ c2: CGPoint,
                       _ p3: CGPoint, t: CGFloat) -> CGPoint {
        let mt = 1 - t
        let a = mt * mt * mt
        let b = 3 * mt * mt * t
        let c = 3 * mt * t * t
        let d = t * t * t
        return CGPoint(x: a * p0.x + b * c1.x + c * c2.x + d * p3.x,
                       y: a * p0.y + b * c1.y + c * c2.y + d * p3.y)
    }

    private func drawPulse(_ context: inout GraphicsContext, at point: CGPoint, color: Color) {
        let glow = Path(ellipseIn: CGRect(x: point.x - 5, y: point.y - 5, width: 10, height: 10))
        context.fill(glow, with: .color(color.opacity(0.22)))
        let core = Path(ellipseIn: CGRect(x: point.x - 2.2, y: point.y - 2.2, width: 4.4, height: 4.4))
        context.fill(core, with: .color(color.opacity(0.95)))
    }
}

/// 首页顶部卡片：把原来的节点技术详情换成「节点出口 + 动态连接图」。
struct NodeExitCard: View {
    @EnvironmentObject private var tunnel: TunnelManager
    let node: Node
    let paths: Int

    private var phase: ConnectionPhase {
        if tunnel.tunnelStale { return .stale }
        if tunnel.connecting { return .connecting }
        if tunnel.connected { return .connected }
        return .disconnected
    }

    private var activeWhere: ExitWhere? {
        if !tunnel.liveActive.isEmpty, let w = tunnel.exitWhere[tunnel.liveActive] {
            return w
        }
        let core = tunnel.coreName(of: node)
        if !core.isEmpty, let w = tunnel.exitWhere[core] { return w }
        if let w = tunnel.exitWhere[node.title] { return w }
        return nil
    }

    private var load: Double {
        guard tunnel.connected else { return 0 }
        let bytes = Double(tunnel.speedUp) + Double(tunnel.speedDown)
        return min(1, max(0, bytes / 8_000_000))
    }

    private var exitTitle: String {
        guard let w = activeWhere else { return "" }
        var text = "\(w.flag) \(w.countryName)"
        if !w.cityName.isEmpty { text += " · \(w.cityName)" }
        return text
    }

    private var hint: String {
        switch phase {
        case .connected: return "正在通过节点探测出口地区与 IP…"
        case .connecting: return "连接后将显示节点实际出口地区与 IP"
        case .stale: return "隧道无响应，暂无出口信息"
        case .disconnected: return "连接后显示节点实际出口地区与 IP"
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            NodeExitGraphic(phase: phase, paths: paths, load: load,
                            flag: activeWhere?.flag, hasExit: activeWhere != nil,
                            rttMs: tunnel.rttMs, lossPct: tunnel.lossPct)

            if let w = activeWhere {
                HStack(spacing: 6) {
                    Text("出口")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text(exitTitle)
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    Spacer(minLength: 6)
                    if !w.address.isEmpty {
                        Text(w.address)
                            .font(.system(.caption, design: .monospaced))
                            .foregroundColor(.secondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                }
                if !w.inCode.isEmpty, !w.outCode.isEmpty,
                   w.inCode.uppercased() != w.outCode.uppercased() {
                    Text("入口 \(ExitFormat.flag(w.inCode)) \(ExitFormat.countryName(w.inCode)) → 出口 \(w.flag) \(w.countryName)")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            } else {
                HStack(spacing: 6) {
                    Text("出口")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text(phase == .connecting ? "连接中…" : "—")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    Spacer()
                }
                Text(hint)
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}

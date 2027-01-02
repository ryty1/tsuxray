import SwiftUI

/// Mesh 组网加入后展示的设备联系动态图：中央本机，周围成员设备，连线动态脉冲。
struct MeshGraphView: View {
    let nodes: [MeshNodeInfo]
    let state: String?
    let selfId: String?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var joined: Bool { state == "in" }
    private var active: Bool { state == "in" || state == "coming" }
    private var paused: Bool { reduceMotion || !joined }

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 24.0, paused: paused)) { timeline in
            GeometryReader { geo in
                let layout = MeshGraphLayout(size: geo.size, nodes: nodes, selfId: selfId)
                ZStack {
                    Canvas { context, size in
                        draw(&context, size: size, layout: layout,
                             time: timeline.date.timeIntervalSinceReferenceDate)
                    }
                    ForEach(layout.items) { item in
                        nodeView(item)
                            .position(item.point)
                    }
                    if layout.hiddenPeers > 0 {
                        Text("另有 \(layout.hiddenPeers) 台设备")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                            .frame(maxWidth: .infinity, alignment: .trailing)
                            .padding(.horizontal, 12)
                            .frame(maxHeight: .infinity, alignment: .bottom)
                            .padding(.bottom, 8)
                    }
                }
            }
        }
        .frame(height: 232)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(LinearGradient(
                    colors: [Color.accentColor.opacity(0.07),
                             linkColor.opacity(active ? 0.07 : 0.02)],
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

    private var linkColor: Color {
        if state == "in" { return .green }
        if state == "coming" { return .orange }
        return .secondary
    }

    private var accessibilityText: String {
        let names = nodes.map { $0.name?.isEmpty == false ? $0.name! : "未命名设备" }
        let status: String
        switch state ?? "" {
        case "in": status = "已加入 Mesh，共 \(nodes.count) 台设备"
        case "coming": status = "正在加入 Mesh，共 \(nodes.count) 台设备"
        default: status = "未加入 Mesh"
        }
        return "\(status)：\(names.joined(separator: "、"))"
    }

    private func tint(_ item: MeshGraphLayout.Item) -> Color {
        guard active else { return .secondary }
        if item.isSelf { return .accentColor }
        if item.isExit { return .green }
        return Color(red: 0.12, green: 0.52, blue: 0.98)
    }

    private func iconName(_ item: MeshGraphLayout.Item) -> String {
        let name = (item.node.name ?? "").lowercased()
        if name.contains("iphone") || name.contains("phone") || name.contains("ipad") {
            return "iphone"
        }
        if item.isSelf { return "iphone" }
        if item.isExit { return "server.rack" }
        return "desktopcomputer"
    }

    private func nodeView(_ item: MeshGraphLayout.Item) -> some View {
        let tint = tint(item)
        let title = (item.node.name?.isEmpty == false ? item.node.name! : (item.isSelf ? "本机" : "设备"))
        return VStack(spacing: 3) {
            ZStack {
                Circle()
                    .fill(tint.opacity(item.isSelf ? 0.18 : 0.14))
                    .frame(width: item.isSelf ? 46 : 40, height: item.isSelf ? 46 : 40)
                Image(systemName: iconName(item))
                    .font(.system(size: item.isSelf ? 18 : 16, weight: .semibold))
                    .foregroundColor(tint)
            }
            HStack(spacing: 3) {
                Text(title)
                    .font(.caption2.weight(item.isSelf ? .semibold : .medium))
                    .foregroundColor(item.isSelf ? .primary : .secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.65)
                if item.isExit && !item.isSelf {
                    Text("出口")
                        .font(.system(size: 8, weight: .bold))
                        .padding(.horizontal, 4)
                        .padding(.vertical, 1)
                        .background(Capsule().fill(Color.green.opacity(0.18)))
                        .foregroundColor(.green)
                }
            }
            .frame(width: 88)
        }
        .opacity(active || item.isSelf ? 1 : 0.55)
    }

    private func draw(_ context: inout GraphicsContext, size: CGSize,
                      layout: MeshGraphLayout, time: Double) {
        let color = linkColor
        let style = StrokeStyle(lineWidth: 1.5, lineCap: .round,
                                dash: joined ? [] : [4, 4])
        let upColor = Color(red: 0.12, green: 0.52, blue: 0.98)
        let downColor = Color(red: 0.10, green: 0.72, blue: 0.45)

        for (index, link) in layout.links.enumerated() {
            let dx = link.to.x - link.from.x
            let dy = link.to.y - link.from.y
            let len = max(1, sqrt(dx * dx + dy * dy))
            let ux = dx / len
            let uy = dy / len
            let startOffset: CGFloat = 27
            let endOffset: CGFloat = 24
            let p0 = CGPoint(x: link.from.x + ux * startOffset,
                             y: link.from.y + uy * startOffset)
            let p1 = CGPoint(x: link.to.x - ux * endOffset,
                             y: link.to.y - uy * endOffset)
            var path = Path()
            path.move(to: p0)
            path.addLine(to: p1)
            context.stroke(path, with: .color(color.opacity(active ? 0.26 : 0.16)),
                           style: style)

            guard joined, !reduceMotion else { continue }
            let speed = 0.48 + 0.06 * Double(index % 3)
            let t1 = (time * speed + link.phase).truncatingRemainder(dividingBy: 1)
            let t2 = 1 - ((time * speed * 0.82 + link.phase + 0.41)
                .truncatingRemainder(dividingBy: 1))
            drawPulse(&context, at: point(p0, p1, CGFloat(t1)), color: upColor)
            drawPulse(&context, at: point(p0, p1, CGFloat(t2)), color: downColor)
        }
    }

    private func point(_ p0: CGPoint, _ p1: CGPoint, _ t: CGFloat) -> CGPoint {
        CGPoint(x: p0.x + (p1.x - p0.x) * t, y: p0.y + (p1.y - p0.y) * t)
    }

    private func drawPulse(_ context: inout GraphicsContext, at point: CGPoint, color: Color) {
        let glow = Path(ellipseIn: CGRect(x: point.x - 5, y: point.y - 5, width: 10, height: 10))
        context.fill(glow, with: .color(color.opacity(0.22)))
        let core = Path(ellipseIn: CGRect(x: point.x - 2.2, y: point.y - 2.2, width: 4.4, height: 4.4))
        context.fill(core, with: .color(color.opacity(0.95)))
    }
}

private struct MeshGraphLayout {
    struct Item: Identifiable {
        let id: String
        let node: MeshNodeInfo
        let isSelf: Bool
        let isExit: Bool
        let point: CGPoint
    }

    struct Link {
        let from: CGPoint
        let to: CGPoint
        let phase: Double
    }

    let items: [Item]
    let links: [Link]
    let hiddenPeers: Int

    init(size: CGSize, nodes: [MeshNodeInfo], selfId: String?) {
        guard !nodes.isEmpty else {
            items = []
            links = []
            hiddenPeers = 0
            return
        }
        let selfIndex = nodes.firstIndex(where: {
            $0.isSelf || ($0.id != nil && $0.id == selfId)
        }) ?? 0
        let selfNode = nodes[selfIndex]
        let allPeers = nodes.enumerated().filter { $0.offset != selfIndex }.map { $0.element }
        let peers = Array(allPeers.prefix(6))
        hiddenPeers = max(0, allPeers.count - peers.count)

        let center = CGPoint(x: size.width / 2, y: size.height / 2 + 2)
        let radiusX = min(max(size.width * 0.29, 60), 108)
        let radiusY = min(max(size.height * 0.27, 42), 58)

        var built: [Item] = [
            Item(id: "self", node: selfNode, isSelf: true, isExit: false, point: center)
        ]
        var builtLinks: [Link] = []
        for (index, peer) in peers.enumerated() {
            let angle: Double
            if peers.count == 1 {
                angle = 0
            } else if peers.count == 2 {
                angle = index == 0 ? 0 : .pi
            } else {
                angle = -.pi / 2 + (2 * .pi * Double(index) / Double(peers.count))
            }
            let point = CGPoint(x: center.x + CGFloat(cos(angle)) * radiusX,
                                y: center.y + CGFloat(sin(angle)) * radiusY)
            built.append(Item(id: "peer-\(index)-\(peer.id ?? "")", node: peer,
                              isSelf: false, isExit: peer.isExit, point: point))
            builtLinks.append(Link(from: center, to: point, phase: Double(index) * 0.27))
        }
        items = built
        links = builtLinks
    }
}

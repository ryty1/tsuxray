import SwiftUI
import AppKit

// MARK: - 启动过渡动画（macOS）
// 与 iOS 使用同一套效果：丝带自左下向右上编织成型 -> 高光扫过 + 橙色翼尖辉光
// -> 轻微呼吸停留 -> 放大淡出，主界面在下方淡入上移。总时长约 1.5s。

struct LaunchRootView<Content: View>: View {
    @State private var splashDone = false
    private let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        ZStack {
            content
                .opacity(splashDone ? 1 : 0)
                .scaleEffect(splashDone ? 1 : 1.04)
                .animation(.easeOut(duration: 0.45), value: splashDone)

            if !splashDone {
                SplashView { splashDone = true }
                    .transition(.opacity)
            }
        }
    }
}

struct SplashView: View {
    var onFinish: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var reveal: CGFloat = 0
    @State private var scale: CGFloat = 0.82
    @State private var shine: CGFloat = -0.3
    @State private var glow: Double = 0
    @State private var exiting = false

    private var launchLogo: Image {
        if let image = NSImage(named: "LaunchLogo") {
            return Image(nsImage: image)
        }
        return Image(systemName: "wind")
    }

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color.white, Color(red: 0.886, green: 0.941, blue: 0.988)],
                startPoint: .top, endPoint: .bottom
            )
            .ignoresSafeArea()

            logo
                .frame(width: 200)
                .scaleEffect(scale * (exiting ? 1.18 : 1))
                .opacity(exiting ? 0 : 1)
                .offset(y: -40)
        }
        .onAppear(perform: run)
    }

    private var logo: some View {
        launchLogo
            .resizable()
            .scaledToFit()
            .mask(
                LinearGradient(
                    stops: [
                        .init(color: .black, location: reveal * 1.25 - 0.28),
                        .init(color: .clear, location: reveal * 1.25 - 0.12),
                    ],
                    startPoint: .bottomLeading, endPoint: .topTrailing
                )
            )
            .overlay(
                LinearGradient(
                    stops: [
                        .init(color: .clear, location: shine),
                        .init(color: .white.opacity(0.55), location: shine + 0.12),
                        .init(color: .clear, location: shine + 0.24),
                    ],
                    startPoint: .bottomLeading, endPoint: .topTrailing
                )
                .mask(launchLogo.resizable().scaledToFit())
            )
            .background(alignment: .topTrailing) {
                Circle()
                    .fill(Color.orange.opacity(0.5 * glow))
                    .frame(width: 90, height: 90)
                    .blur(radius: 28)
                    .offset(x: -6, y: 6)
            }
    }

    private func run() {
        if reduceMotion {
            reveal = 1; scale = 1
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { finish() }
            return
        }
        withAnimation(.easeOut(duration: 0.8)) { reveal = 1 }
        withAnimation(.spring(response: 0.65, dampingFraction: 0.72)) { scale = 1 }
        withAnimation(.easeInOut(duration: 0.45).delay(0.65)) { shine = 1.1 }
        withAnimation(.easeInOut(duration: 0.25).delay(0.75)) { glow = 1 }
        withAnimation(.easeInOut(duration: 0.3).delay(1.0)) { glow = 0 }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.3) { finish() }
    }

    private func finish() {
        withAnimation(.easeOut(duration: 0.45)) { exiting = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) { onFinish() }
    }
}

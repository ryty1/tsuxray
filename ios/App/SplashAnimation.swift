import SwiftUI

// MARK: - 启动过渡动画
// 设计: 丝带自左下向右上"编织成型"显现 -> 高光扫过 + 橙色翼尖辉光
//       -> 轻微呼吸停留 -> 放大淡出, 主界面在下方淡入上移
// 总时长约 1.5s, 纯视觉层, 不阻塞主界面加载。
//
// 接入步骤:
// 1. 把 logo-transparent-1024.png 拖进 Assets.xcassets, 命名 LaunchLogo
// 2. LaunchScreen 只设纯白背景 (和下面渐变顶部一致), 不要放图, 避免和动画第一帧跳变
// 3. App 入口用 RootView 包住原来的 ContentView

struct RootView: View {
    @State private var splashDone = false

    var body: some View {
        ZStack {
            ContentView()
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

    @State private var reveal: CGFloat = 0      // 0 -> 1 丝带显现
    @State private var scale: CGFloat = 0.82    // 落定缩放
    @State private var shine: CGFloat = -0.3    // 高光位置
    @State private var glow: Double = 0         // 翼尖辉光
    @State private var exiting = false          // 退出过渡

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
        Image("LaunchLogo")
            .resizable()
            .scaledToFit()
            // 描绘显现: 斜向柔边遮罩自左下扫向右上翼尖
            .mask(
                LinearGradient(
                    stops: [
                        .init(color: .black, location: reveal * 1.25 - 0.28),
                        .init(color: .clear, location: reveal * 1.25 - 0.12),
                    ],
                    startPoint: .bottomLeading, endPoint: .topTrailing
                )
            )
            // 高光扫过: 亮带只落在 logo 像素上
            .overlay(
                LinearGradient(
                    stops: [
                        .init(color: .clear, location: shine),
                        .init(color: .white.opacity(0.55), location: shine + 0.12),
                        .init(color: .clear, location: shine + 0.24),
                    ],
                    startPoint: .bottomLeading, endPoint: .topTrailing
                )
                .mask(Image("LaunchLogo").resizable().scaledToFit())
            )
            // 橙色翼尖辉光 (翼尖约在 logo 右上 86% / 16% 处)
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
            // 减弱动态效果: 直接淡出, 不做描绘和高光
            reveal = 1; scale = 1
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { finish() }
            return
        }
        // 0.00-0.80 丝带显现 + 缩放落定 (轻微过冲)
        withAnimation(.easeOut(duration: 0.8)) { reveal = 1 }
        withAnimation(.spring(response: 0.65, dampingFraction: 0.72)) { scale = 1 }
        // 0.65-1.10 高光扫过 + 翼尖辉光
        withAnimation(.easeInOut(duration: 0.45).delay(0.65)) { shine = 1.1 }
        withAnimation(.easeInOut(duration: 0.25).delay(0.75)) { glow = 1 }
        withAnimation(.easeInOut(duration: 0.3).delay(1.0)) { glow = 0 }
        // 1.30 退出: 放大淡出, 主界面同步淡入
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.3) { finish() }
    }

    private func finish() {
        withAnimation(.easeOut(duration: 0.45)) { exiting = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) { onFinish() }
    }
}

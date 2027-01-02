import SwiftUI
import UIKit

/// 全局毛玻璃风格：柔和渐变 + 色晕，列表/表单透明后从下方透出。
/// iOS 26+ 使用原生 Liquid Glass（glassEffect），旧系统回退到 ultraThinMaterial。
struct AppGlassBackground: View {
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        ZStack {
            LinearGradient(
                colors: colorScheme == .dark
                    ? [Color(red: 0.04, green: 0.06, blue: 0.11),
                       Color(red: 0.07, green: 0.09, blue: 0.16),
                       Color(red: 0.04, green: 0.07, blue: 0.13)]
                    : [Color(red: 0.91, green: 0.96, blue: 1.00),
                       Color(red: 0.97, green: 0.98, blue: 1.00),
                       Color(red: 0.90, green: 0.97, blue: 0.99)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            Circle()
                .fill(Color(red: 0.10, green: 0.52, blue: 0.98)
                    .opacity(colorScheme == .dark ? 0.26 : 0.18))
                .frame(width: 320, height: 320)
                .blur(radius: 82)
                .offset(x: -150, y: -290)
            Circle()
                .fill(Color(red: 0.10, green: 0.72, blue: 0.95)
                    .opacity(colorScheme == .dark ? 0.20 : 0.16))
                .frame(width: 300, height: 300)
                .blur(radius: 90)
                .offset(x: 150, y: 130)
            Circle()
                .fill(Color(red: 1.00, green: 0.44, blue: 0.10)
                    .opacity(colorScheme == .dark ? 0.13 : 0.11))
                .frame(width: 240, height: 240)
                .blur(radius: 84)
                .offset(x: 150, y: -260)
        }
        .ignoresSafeArea()
    }
}

/// 列表/表单 Section 的毛玻璃行背景（保持原生分组圆角与分隔线）。
struct GlassRowFill: View {
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        Rectangle()
            .fill(.ultraThinMaterial)
            .overlay(
                Color.white.opacity(colorScheme == .dark ? 0.03 : 0.22)
            )
    }
}

extension View {
    /// 把页面主 List/Form 设为透明，并铺上全局渐变+色晕背景。
    @ViewBuilder
    func glassScrollBackground() -> some View {
        if #available(iOS 16.0, *) {
            self.scrollContentBackground(.hidden)
                .background(AppGlassBackground())
        } else {
            self.background(AppGlassBackground())
        }
    }

    /// 玻璃卡片表面：iOS 26+ 原生 Liquid Glass，旧系统用毛玻璃材质。
    @ViewBuilder
    func glassSurface(cornerRadius: CGFloat = 20, tint: Color? = nil) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        if #available(iOS 26.0, *) {
            let glass: Glass = tint.map { Glass.regular.tint($0) } ?? .regular
            self.glassEffect(glass, in: shape)
        } else {
            self.background(
                shape
                    .fill(.ultraThinMaterial)
                    .overlay(
                        shape.strokeBorder(Color.white.opacity(0.38), lineWidth: 0.8)
                    )
                    .shadow(color: Color.black.opacity(0.08), radius: 12, x: 0, y: 4)
            )
        }
    }
}

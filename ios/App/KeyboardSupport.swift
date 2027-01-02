import SwiftUI
import UIKit

enum Keyboard {
    /// 收起当前 TextField / TextEditor 的焦点与键盘。
    static func dismiss() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder),
                                        to: nil, from: nil, for: nil)
    }
}

extension View {
    /// iOS 16+ 支持拖动列表/表单交互式收起键盘；iOS 15 用键盘工具栏「完成」收起。
    @ViewBuilder
    func dismissKeyboardOnScroll() -> some View {
        if #available(iOS 16.0, *) {
            self.scrollDismissesKeyboard(.interactively)
        } else {
            self
        }
    }
}

import SwiftUI
import UIKit

@main
struct TsuXrayApp: App {
    @StateObject private var state = AppState()
    @StateObject private var tunnel = TunnelManager()
    @StateObject private var updates = UpdateChecker()

    init() {
        if #unavailable(iOS 16.0) {
            UITableView.appearance().backgroundColor = .clear
            UICollectionView.appearance().backgroundColor = .clear
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(state)
                .environmentObject(tunnel)
                .environmentObject(updates)
                .task {
                    await tunnel.load()
                    await updates.autoCheck()
                }
        }
    }
}

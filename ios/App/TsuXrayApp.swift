import SwiftUI
import UIKit

@main
struct TsuXrayApp: App {
    @StateObject private var state = AppState()
    @StateObject private var tunnel = TunnelManager()
    @StateObject private var updates = UpdateChecker()

    var body: some Scene {
        WindowGroup {
            ContentView()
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

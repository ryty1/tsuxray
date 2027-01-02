import Foundation
import UIKit

/// App 版本信息：直接从 Info.plist 读取，避免和打包版本不一致。
enum AppInfo {
    static var version: String {
        (Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String) ?? "—"
    }

    static var build: Int {
        Int((Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String) ?? "") ?? 0
    }

    static var versionText: String {
        build > 0 ? "\(version) (build \(build))" : version
    }
}

struct AppUpdate: Identifiable, Equatable {
    let version: String
    let build: Int
    let url: URL
    let assetName: String

    var id: Int { build }

    var displayText: String {
        version.isEmpty ? "build \(build)" : "\(version) (build \(build))"
    }
}

/// 检查 GitHub Releases 是否有新的 iOS 构建；有更新时在 App 内弹窗提示。
/// 非 APNs 远程推送：启动/回前台及手动点击时查询 GitHub API，最新 Release 有更高 build 即提示。
@MainActor
final class UpdateChecker: ObservableObject {
    @Published private(set) var latest: AppUpdate?
    @Published private(set) var checking = false
    @Published private(set) var hasUpdate = false
    @Published private(set) var statusText = "尚未检查"
    @Published var available: AppUpdate?

    private let defaults = UserDefaults.standard
    private let apiURL = URL(string: "https://api.github.com/repos/ryty1/tsuxray/releases?per_page=20")!
    private let checkInterval: TimeInterval = 6 * 3600

    private let keyVersion = "update.latest.version"
    private let keyBuild = "update.latest.build"
    private let keyURL = "update.latest.url"
    private let keyAsset = "update.latest.asset"
    private let keyCheckedAt = "update.lastCheck"
    private let keyNotifiedBuild = "update.notifiedBuild"

    init() {
        if let version = defaults.string(forKey: keyVersion),
           let buildString = defaults.string(forKey: keyBuild),
           let build = Int(buildString),
           let urlString = defaults.string(forKey: keyURL),
           let url = URL(string: urlString) {
            let cached = AppUpdate(version: version, build: build, url: url,
                                   assetName: defaults.string(forKey: keyAsset) ?? "")
            latest = cached
            hasUpdate = isNewer(cached)
            statusText = hasUpdate ? "发现新版本 build \(build)" : "已是最新（build \(AppInfo.build)）"
        }
    }

    /// 自动检查：最多每 6 小时请求一次 GitHub；同一版本只自动提示一次。
    func autoCheck() async {
        let last = defaults.double(forKey: keyCheckedAt)
        if Date().timeIntervalSince1970 - last < checkInterval {
            if let latest { apply(latest, manual: false) }
            return
        }
        await check(manual: false)
    }

    /// 手动检查：无论是否提示过都会显示结果；有更新时一定弹窗。
    func check(manual: Bool) async {
        if checking { return }
        checking = true
        if manual { statusText = "检查中…" }
        defer { checking = false }
        do {
            let found = try await fetchLatest()
            latest = found
            saveCache(found)
            apply(found, manual: manual)
        } catch {
            if manual {
                statusText = "检查失败：\(error.localizedDescription)"
            } else if latest == nil {
                statusText = "尚未检查"
            }
        }
    }

    private func apply(_ release: AppUpdate, manual: Bool) {
        guard isNewer(release) else {
            hasUpdate = false
            statusText = "已是最新（build \(AppInfo.build)）"
            return
        }
        hasUpdate = true
        statusText = "发现新版本 build \(release.build)"
        let notified = defaults.integer(forKey: keyNotifiedBuild)
        if manual || notified != release.build {
            available = release
            defaults.set(release.build, forKey: keyNotifiedBuild)
        }
    }

    private func isNewer(_ release: AppUpdate) -> Bool {
        let currentBuild = AppInfo.build
        if release.build != currentBuild { return release.build > currentBuild }
        return release.version.compare(AppInfo.version, options: .numeric) == .orderedDescending
    }

    private func saveCache(_ release: AppUpdate) {
        defaults.set(release.version, forKey: keyVersion)
        defaults.set(String(release.build), forKey: keyBuild)
        defaults.set(release.url.absoluteString, forKey: keyURL)
        defaults.set(release.assetName, forKey: keyAsset)
        defaults.set(Date().timeIntervalSince1970, forKey: keyCheckedAt)
    }

    private func fetchLatest() async throws -> AppUpdate {
        var request = URLRequest(url: apiURL)
        request.timeoutInterval = 15
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("TsuBasa-iOS", forHTTPHeaderField: "User-Agent")
        request.setValue("no-cache", forHTTPHeaderField: "Cache-Control")
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw UpdateCheckError.http(0) }
        guard http.statusCode == 200 else { throw UpdateCheckError.http(http.statusCode) }
        guard let rows = try JSONSerialization.jsonObject(with: data) as? [[String: Any]] else {
            throw UpdateCheckError.badData
        }
        var best: AppUpdate?
        for row in rows where !(row["draft"] as? Bool ?? false) {
            let urlString = (row["html_url"] as? String) ?? "https://github.com/ryty1/tsuxray/releases"
            guard let url = URL(string: urlString) else { continue }
            let assets = (row["assets"] as? [[String: Any]]) ?? []
            for asset in assets {
                let name = (asset["name"] as? String) ?? ""
                guard let parsed = Self.parseIPA(name) else { continue }
                let item = AppUpdate(version: parsed.version, build: parsed.build,
                                     url: url, assetName: name)
                if best == nil || item.build > best!.build { best = item }
            }
        }
        guard let best else { throw UpdateCheckError.noRelease }
        return best
    }

    /// 从 Release 资产名 `TsuBasa-0.4.7-build101.ipa` 解析版本与 build。
    private static func parseIPA(_ name: String) -> (version: String, build: Int)? {
        guard name.hasPrefix("TsuBasa-"), name.hasSuffix(".ipa") else { return nil }
        let core = String(name.dropFirst("TsuBasa-".count).dropLast(4))
        guard let range = core.range(of: "-build", options: .backwards) else { return nil }
        let version = String(core[..<range.lowerBound])
        guard !version.isEmpty, let build = Int(core[range.upperBound...]) else { return nil }
        return (version, build)
    }
}

enum UpdateCheckError: LocalizedError {
    case http(Int)
    case badData
    case noRelease

    var errorDescription: String? {
        switch self {
        case .http(let code): return code > 0 ? "GitHub 返回 HTTP \(code)" : "GitHub 返回异常"
        case .badData: return "GitHub 返回内容无法解析"
        case .noRelease: return "没有找到可用的 iOS 发布"
        }
    }
}

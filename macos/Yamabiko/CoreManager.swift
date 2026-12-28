import Foundation
import AppKit
import ServiceManagement

struct CoreStatusStats: Decodable {
    var rtt_ms: Double?
    var loss_pct: Double?
    var bytes_up: Int64?
    var bytes_down: Int64?
}

struct CoreStatus: Decodable {
    var active: String?
    var version: String?
    var offline: Bool?
    var stats: CoreStatusStats?
    // Legacy flat fields (older cores/panel), kept as fallback.
    var rtt_ms: Double?
    var loss_pct: Double?
    var bytes_up: Int64?
    var bytes_down: Int64?
}

@MainActor
final class CoreManager: ObservableObject {
    static weak var shared: CoreManager?
    @Published var running = false
    @Published var activeNode = ""
    var lastRestartWant = ""
    @Published var coreVersion = ""
    @Published var rttText = "—"
    @Published var speedText = ""
    private var lastBytes: (up: Int64, down: Int64, at: Date)?
    @Published var busy = false
    @Published var message = ""
    @Published var panelReady = false
    @Published var reloadToken = 0

    @Published var selectedMode: String {
        didSet { UserDefaults.standard.set(selectedMode, forKey: "selectedMode") }
    }
    @Published var autoStartCore: Bool {
        didSet { UserDefaults.standard.set(autoStartCore, forKey: "autoStartCore") }
    }
    @Published var appearance: String {
        didSet {
            UserDefaults.standard.set(appearance, forKey: "appearance")
            applyAppearance()
        }
    }
    @Published var launchAtLogin: Bool = false

    let panelURL = URL(string: "http://127.0.0.1:9377/")!
    private var panelProcess: Process?
    private var timer: Timer?

    private var supportDir: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Application Support/Yamabiko")
    }
    private var logDir: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Logs/Yamabiko")
    }
    private var binDir: URL { supportDir.appendingPathComponent("bin") }
    private var coreBin: URL { binDir.appendingPathComponent("yamabiko") }
    private var panelBin: URL { binDir.appendingPathComponent("yamabiko-panel") }
    private var runner: URL { binDir.appendingPathComponent("run-core.sh") }
    var configPath: URL { supportDir.appendingPathComponent("yamabiko.toml") }
    private var socksConfigPath: URL { supportDir.appendingPathComponent("yamabiko-socks.toml") }
    var logPath: URL { logDir.appendingPathComponent("yamabiko.log") }
    private var panelLogPath: URL { logDir.appendingPathComponent("panel.log") }
    private var pidPath: URL { supportDir.appendingPathComponent("yamabiko.pid") }

    init() {
        selectedMode = UserDefaults.standard.string(forKey: "selectedMode") ?? "tun"
        autoStartCore = UserDefaults.standard.bool(forKey: "autoStartCore")
        appearance = UserDefaults.standard.string(forKey: "appearance") ?? "system"
        launchAtLogin = (SMAppService.mainApp.status == .enabled)
        CoreManager.shared = self
        applyAppearance()
        prepareFiles()
        Task {
            await ensurePanel()
            await refreshStatus()
            if autoStartCore && !running {
                startCore()
            }
        }
        timer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                await self?.refreshStatus()
            }
        }
    }

    // MARK: - Setup

    private func applyAppearance() {
        switch appearance {
        case "light": NSApp.appearance = NSAppearance(named: .aqua)
        case "dark": NSApp.appearance = NSAppearance(named: .darkAqua)
        default: NSApp.appearance = nil
        }
    }

    private func prepareFiles() {
        let fm = FileManager.default
        try? fm.createDirectory(at: supportDir, withIntermediateDirectories: true)
        try? fm.createDirectory(at: logDir, withIntermediateDirectories: true)
        try? fm.createDirectory(at: binDir, withIntermediateDirectories: true)
        if !fm.fileExists(atPath: logPath.path) { fm.createFile(atPath: logPath.path, contents: nil) }
        if !fm.fileExists(atPath: panelLogPath.path) { fm.createFile(atPath: panelLogPath.path, contents: nil) }

        // Install bundled binaries into Application Support so we can chmod
        // them without touching the signed app bundle.
        let items: [(String, String?, URL)] = [
            ("yamabiko", nil, coreBin),
            ("yamabiko-panel", nil, panelBin),
            ("run-core", "sh", runner),
        ]
        for (name, ext, dest) in items {
            guard let src = Bundle.main.url(forResource: name, withExtension: ext) else { continue }
            let srcData = try? Data(contentsOf: src)
            let dstData = try? Data(contentsOf: dest)
            if srcData != dstData {
                try? fm.removeItem(at: dest)
                try? fm.copyItem(at: src, to: dest)
            }
            try? fm.setAttributes([.posixPermissions: 0o755], ofItemAtPath: dest.path)
        }

        if !fm.fileExists(atPath: configPath.path),
           let example = Bundle.main.url(forResource: "yamabiko.example", withExtension: "toml") {
            try? fm.copyItem(at: example, to: configPath)
            message = "首次使用：已创建配置文件，请先在「设置」里打开配置，填写 password 和服务器地址（exits 或 nodes），保存后再启动。"
        }
    }

    private func configIsPlaceholder() -> Bool {
        guard let text = try? String(contentsOf: configPath, encoding: .utf8) else { return true }
        for line in text.split(separator: "\n") {
            let t = line.trimmingCharacters(in: .whitespaces)
            if t.hasPrefix("#") { continue }
            if t.contains("tsubasa://") && !t.contains(".example") { return false }
        }
        return true
    }

    // MARK: - Panel

    func ensurePanel() async {
        // Kill any orphan panel from a previous version holding 9377.
        let kill = Process(); kill.executableURL = URL(fileURLWithPath: "/bin/sh")
        kill.arguments = ["-c", "lsof -ti tcp:9377 -sTCP:LISTEN | xargs kill 2>/dev/null; sleep 0.3"]
        try? kill.run(); kill.waitUntilExit()
        let proc = Process()
        proc.executableURL = panelBin
        proc.arguments = ["-listen", "127.0.0.1:9377", "-control", "127.0.0.1:9301", "-config", configPath.path]
        if let handle = try? FileHandle(forWritingTo: panelLogPath) {
            handle.seekToEndOfFile()
            proc.standardOutput = handle
            proc.standardError = handle
        }
        proc.standardInput = FileHandle.nullDevice
        do {
            try proc.run()
            panelProcess = proc
        } catch {
            message = "本地面板启动失败：\(error.localizedDescription)"
            return
        }
        for _ in 0..<20 {
            try? await Task.sleep(nanoseconds: 250_000_000)
            if await panelHealthy() {
                panelReady = true
                reloadToken += 1
                return
            }
        }
    }

    private func panelHealthy() async -> Bool {
        guard let url = URL(string: "http://127.0.0.1:9377/api/health") else { return false }
        var req = URLRequest(url: url)
        req.timeoutInterval = 1
        guard let (_, resp) = try? await URLSession.shared.data(for: req),
              let http = resp as? HTTPURLResponse, http.statusCode == 200 else { return false }
        return true
    }

    func stopPanel() {
        panelProcess?.terminate()
        panelProcess = nil
    }

    // MARK: - Status

    static func rate(_ bytesPerSec: Double) -> String {
        if bytesPerSec < 1024 { return String(format: "%.0fB/s", bytesPerSec) }
        if bytesPerSec < 1024 * 1024 { return String(format: "%.0fK/s", bytesPerSec / 1024) }
        return String(format: "%.1fM/s", bytesPerSec / 1024 / 1024)
    }

    func refreshStatus() async {
        // 313.33: ask the panel (which talks to the core's unix control socket)
        // so status works whether control is TCP+unix or unix only.
        guard let url = URL(string: "http://127.0.0.1:9377/api/status") else { return }
        var req = URLRequest(url: url)
        req.timeoutInterval = 1.5
        do {
            let (data, resp) = try await URLSession.shared.data(for: req)
            guard let http = resp as? HTTPURLResponse, http.statusCode == 200 else {
                running = false
                return
            }
            let status = try JSONDecoder().decode(CoreStatus.self, from: data)
            if status.offline == true {
                running = false
                activeNode = status.active ?? ""
                coreVersion = ""
                rttText = "—"
                speedText = ""
                lastBytes = nil
                return
            }
            running = true
            activeNode = status.active ?? ""
            coreVersion = status.version ?? ""
            let st = status.stats
            let rtt = st?.rtt_ms ?? status.rtt_ms
            if let rtt = rtt, rtt > 0 {
                rttText = String(format: "%.0f ms", rtt)
            } else {
                rttText = "—"
            }
            let now = Date()
            if let up = st?.bytes_up ?? status.bytes_up, let down = st?.bytes_down ?? status.bytes_down {
                if let last = lastBytes {
                    let dt = max(now.timeIntervalSince(last.at), 0.1)
                    let upRate = Double(max(up - last.up, 0)) / dt
                    let downRate = Double(max(down - last.down, 0)) / dt
                    speedText = "↑\(Self.rate(upRate)) ↓\(Self.rate(downRate))"
                }
                lastBytes = (up, down, now)
            }
        } catch {
            running = false
            rttText = "—"
            speedText = ""
            lastBytes = nil
        }
    }

    var statusLine: String {
        if running {
            return activeNode.isEmpty ? "运行中" : "运行中 · \(activeNode)"
        }
        return "未运行"
    }

    // MARK: - Start / stop core

    func startCore() {
        guard !busy else { return }
        if running {
            message = "Yamabiko 已在运行，如需切换模式请先停止。"
            return
        }
        prepareFiles()
        if configIsPlaceholder() {
            message = "还不能启动：配置文件里仍是示例占位内容（main.example）。请填写 password 和真实服务器地址后保存，再启动。"
            openConfig()
            return
        }
        busy = true
        message = selectedMode == "tun" ? "正在启动 TUN 模式，需要管理员密码…" : "正在启动本地代理…"
        Task {
            await ensurePanel()
            let ok: Bool
            let detail: String
            if selectedMode == "tun" {
                (ok, detail) = await startTUN()
            } else {
                (ok, detail) = await startSOCKS()
            }
            busy = false
            try? await Task.sleep(nanoseconds: 800_000_000)
            await refreshStatus()
            if ok && running {
                message = selectedMode == "tun"
                    ? "已启动（TUN 全局模式）。当前节点：\(activeNode.isEmpty ? "—" : activeNode)"
                    : "已启动本地代理：SOCKS5 / HTTP 127.0.0.1:1080。"
                reloadToken += 1
            } else if ok {
                message = "核心进程已拉起但控制接口未响应，请查看日志。\(detail)"
            } else {
                message = "启动失败。\(detail) 日志：\(logPath.path)"
            }
        }
    }

    private var helperPath: String { "/Library/PrivilegedHelperTools/yamabiko-helper" }
    private var helperInstalled: Bool {
        FileManager.default.fileExists(atPath: helperPath)
            && FileManager.default.fileExists(atPath: "/etc/sudoers.d/yamabiko")
    }

    // One-time install: root-owned helper + passwordless sudo rule for it.
    // After this, TUN start/stop never asks for a password again.
    private func installHelper() async -> (Bool, String) {
        guard let src = Bundle.main.url(forResource: "yamabiko-helper", withExtension: nil) else {
            return (false, "应用包里缺少特权助手文件。")
        }
        let user = NSUserName()
        let cmd = "/bin/mkdir -p /Library/PrivilegedHelperTools && "
            + "/bin/cp \(shellQuote(src.path)) \(shellQuote(helperPath)) && "
            + "/usr/sbin/chown root:wheel \(shellQuote(helperPath)) && "
            + "/bin/chmod 755 \(shellQuote(helperPath)) && "
            + "/usr/bin/printf '%s\\n' \(shellQuote("\(user) ALL=(root) NOPASSWD: \(helperPath)")) > /etc/sudoers.d/yamabiko && "
            + "/usr/sbin/chown root:wheel /etc/sudoers.d/yamabiko && "
            + "/bin/chmod 440 /etc/sudoers.d/yamabiko && "
            + "/usr/sbin/visudo -c -f /etc/sudoers.d/yamabiko"
        return await runAdmin(cmd)
    }

    private func runHelper(_ action: String) async -> (Bool, String) {
        let helper = helperPath
        return await Task.detached {
            let proc = Process()
            proc.executableURL = URL(fileURLWithPath: "/usr/bin/sudo")
            proc.arguments = ["-n", helper, action]
            let pipe = Pipe()
            proc.standardOutput = pipe
            proc.standardError = pipe
            do {
                try proc.run()
                proc.waitUntilExit()
                let out = String(data: pipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
                return (proc.terminationStatus == 0, out.trimmingCharacters(in: .whitespacesAndNewlines))
            } catch {
                return (false, error.localizedDescription)
            }
        }.value
    }

    private func startTUN() async -> (Bool, String) {
        // Passwordless via privileged helper; install/update it once
        // (one admin password) when missing or outdated.
        let bundled = Bundle.main.url(forResource: "yamabiko-helper", withExtension: nil)
            .flatMap { try? Data(contentsOf: $0) }
        let installed = try? Data(contentsOf: URL(fileURLWithPath: helperPath))
        if !helperInstalled || bundled != installed {
            message = "首次启动需安装特权助手，请输入管理员密码（仅此一次）…"
            let (ok, detail) = await installHelper()
            if !ok { return (false, "特权助手安装失败：\(detail)") }
        }
        message = "正在启动 TUN 模式…"
        return await runHelper("start")
    }

    private func setSystemProxy(_ on: Bool) {
        let cmd = on
          ? "for s in Wi-Fi Ethernet; do networksetup -setsocksfirewallproxy \"$s\" 127.0.0.1 1080 2>/dev/null; networksetup -setsocksfirewallproxystate \"$s\" on 2>/dev/null; networksetup -setwebproxy \"$s\" 127.0.0.1 1080 2>/dev/null; networksetup -setwebproxystate \"$s\" on 2>/dev/null; networksetup -setsecurewebproxy \"$s\" 127.0.0.1 1080 2>/dev/null; networksetup -setsecurewebproxystate \"$s\" on 2>/dev/null; done"
          : "for s in Wi-Fi Ethernet; do networksetup -setsocksfirewallproxystate \"$s\" off 2>/dev/null; networksetup -setwebproxystate \"$s\" off 2>/dev/null; networksetup -setsecurewebproxystate \"$s\" off 2>/dev/null; done"
        let proc = Process(); proc.executableURL = URL(fileURLWithPath: "/bin/sh")
        proc.arguments = ["-c", cmd]; try? proc.run(); proc.waitUntilExit()
    }

    private func startSOCKS() async -> (Bool, String) {
        makeSocksConfig()
        setSystemProxy(true)
        let runnerPath = runner.path
        let args = [coreBin.path, socksConfigPath.path, logPath.path, pidPath.path]
        return await Task.detached {
            let proc = Process()
            proc.executableURL = URL(fileURLWithPath: "/bin/sh")
            proc.arguments = [runnerPath] + args
            do {
                try proc.run()
                proc.waitUntilExit()
                return (proc.terminationStatus == 0, "")
            } catch {
                return (false, error.localizedDescription)
            }
        }.value
    }

    private func makeSocksConfig() {
        guard let text = try? String(contentsOf: configPath, encoding: .utf8) else { return }
        var out: [String] = []
        var inserted = false
        for line in text.components(separatedBy: "\n") {
            let t = line.trimmingCharacters(in: .whitespaces)
            if t.hasPrefix("active") && t.contains("=") { out = [t] }
        }
        for line in text.components(separatedBy: "\n") {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("active") && trimmed.contains("=") { continue }
            if trimmed.hasPrefix("tun-addr") || trimmed.hasPrefix("tun =") || trimmed.hasPrefix("tun=")
                || trimmed.hasPrefix("socks-listen") {
                continue
            }
            if trimmed.hasPrefix("[") && !inserted {
                out.append("socks-listen = \"127.0.0.1:1080\"")
                inserted = true
            }
            out.append(line)
        }
        if !inserted { out.append("socks-listen = \"127.0.0.1:1080\"") }
        try? out.joined(separator: "\n").write(to: socksConfigPath, atomically: true, encoding: .utf8)
    }

    func stopCore(completion: (() -> Void)? = nil) {
        setSystemProxy(false)
        guard !busy else { completion?(); return }
        busy = true
        message = "正在停止…"
        Task {
            if let url = URL(string: "http://127.0.0.1:9377/api/quit") {
                var req = URLRequest(url: url)
                req.httpMethod = "POST"
                req.setValue("1", forHTTPHeaderField: "X-Yamabiko-Panel")
                req.timeoutInterval = 5
                _ = try? await URLSession.shared.data(for: req)
            }
            for _ in 0..<6 {
                try? await Task.sleep(nanoseconds: 700_000_000)
                await refreshStatus()
                if !running { break }
            }
            if running {
                let kill = Process(); kill.executableURL = URL(fileURLWithPath: "/usr/bin/pkill")
                kill.arguments = ["-x", "yamabiko"]; try? kill.run(); kill.waitUntilExit()
                try? await Task.sleep(nanoseconds: 800_000_000)
                await refreshStatus()
            }
            if running {
                if helperInstalled {
                    _ = await runHelper("stop")
                } else {
                    _ = await runAdmin("/usr/bin/pkill -x yamabiko")
                }
                try? await Task.sleep(nanoseconds: 800_000_000)
                await refreshStatus()
            }
            busy = false
            message = running ? "停止失败，进程仍在运行，请查看日志。" : "已停止 Yamabiko。"
            reloadToken += 1
            completion?()
        }
    }

    func restartCore() {
        if running {
            stopCore { [weak self] in
                Task { @MainActor in self?.startCore() }
            }
        } else {
            startCore()
        }
    }

    func quitApp() {
        if running {
            stopCore { [weak self] in
                Task { @MainActor in
                    self?.stopPanel()
                    CoreManager.terminateNow()
                }
            }
        } else {
            stopPanel()
            NSApp.terminate(nil)
        }
    }

    private static func terminateNow() {
        NSApp.terminate(nil)
    }

    // MARK: - Helpers

    private func shellQuote(_ s: String) -> String {
        "'" + s.replacingOccurrences(of: "'", with: "'\\''") + "'"
    }

    private func runAdmin(_ command: String) async -> (Bool, String) {
        let escaped = command
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
        let source = "do shell script \"\(escaped)\" with administrator privileges"
        return await Task.detached {
            var error: NSDictionary?
            let script = NSAppleScript(source: source)
            let result = script?.executeAndReturnError(&error)
            if let error {
                let number = (error[NSAppleScript.errorNumber] as? NSNumber)?.intValue ?? 0
                if number == -128 {
                    return (false, "已取消（需要管理员密码）。")
                }
                let msg = (error[NSAppleScript.errorMessage] as? String) ?? "未知错误"
                return (false, msg)
            }
            return (true, result?.stringValue ?? "")
        }.value
    }

    func setLaunchAtLogin(_ enabled: Bool) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
            launchAtLogin = (SMAppService.mainApp.status == .enabled)
        } catch {
            message = "开机自启设置失败：\(error.localizedDescription)"
            launchAtLogin = (SMAppService.mainApp.status == .enabled)
        }
    }

    func openConfig() {
        prepareFiles()
        NSWorkspace.shared.open(configPath)
    }

    func openLog() {
        NSWorkspace.shared.open(logPath)
    }

    func openSupportFolder() {
        NSWorkspace.shared.open(supportDir)
    }
}

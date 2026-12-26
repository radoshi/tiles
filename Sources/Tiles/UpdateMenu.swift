import AppKit

// Checking and installing are two separate decisions. Closing the alert
// leaves an Update Available item in the menu for the rest of this session.
@MainActor
final class UpdateMenu: NSObject {
    private let item = NSMenuItem()
    private let shortcuts: Shortcuts
    private var available: Update?
    private(set) var installing = false

    init(shortcuts: Shortcuts) {
        self.shortcuts = shortcuts
        super.init()
        item.target = self
        reset()
    }

    func add(to menu: NSMenu) {
        menu.addItem(item)
    }

    private func reset() {
        item.title = available.map { "Update Available (\($0.version))" } ?? "Check for Updates…"
        item.action = #selector(choose)
    }

    @objc private func choose() {
        guard item.action != nil else { return }
        item.action = nil  // AppKit disables the item until the request finishes.
        Task {
            do {
                if let available {
                    try await install(available)
                } else {
                    try await check()
                }
            } catch {
                installing = false
                available = nil
                report(error)
            }
            reset()
        }
    }

    private func check() async throws {
        item.title = "Checking for Updates…"
        guard let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String
        else { throw Update.Problem.invalidApp }
        guard let update = try await Update.check(current: version) else {
            alert("Tiles is up to date", "You’re running Tiles \(version).")
            return
        }
        _ = try Update.installedApp()
        available = update
        if alert("Tiles \(update.version) is available",
                 "Tiles will download the update, verify it and restart. Your shortcuts and settings will stay in place.",
                 action: "Update and Restart") {
            try await install(update)
        }
    }

    private func install(_ update: Update) async throws {
        let app = try Update.installedApp()
        item.title = "Downloading Tiles \(update.version)…"
        let data = try await update.download()
        item.title = "Verifying and Installing…"
        installing = true
        // Keep this process alive until macOS confirms launch. Release our
        // shortcuts first so the new process can register the same keys.
        try await update.install(data, at: app) { [self] in
            shortcuts.suspend()
            let config = NSWorkspace.OpenConfiguration()
            config.createsNewApplicationInstance = true
            config.allowsRunningApplicationSubstitution = false
            config.activates = false
            do {
                let next = try await NSWorkspace.shared.openApplication(at: app, configuration: config)
                guard next.processIdentifier != getpid(), next.bundleURL?.path == app.path,
                      !next.isTerminated else {
                    throw Update.Problem.launchFailed
                }
            } catch {
                shortcuts.resume()
                throw Update.Problem.launchFailed
            }
        }
        installing = false
        NSApp.terminate(nil)
    }

    private func report(_ error: Error) {
        switch error {
        case Update.Problem.manualInstall:
            if alert("Install Tiles from the disk image",
                     "Only a writable release in Applications can update itself. You can download the latest version from GitHub.",
                     action: "View Release") {
                NSWorkspace.shared.open(URL(string: "https://github.com/radoshi/tiles/releases/latest")!)
            }
        case Update.Problem.incompatible:
            alert("This update needs a newer version of macOS", "You can keep using this version of Tiles.")
        case Update.Problem.launchFailed:
            alert("Tiles couldn’t restart", "Your previous version was restored. You can keep using it.")
        case Update.Problem.recovery(let backup):
            NSWorkspace.shared.activateFileViewerSelecting([backup])
            alert("Tiles couldn’t restart", "Restore the previous copy shown in Finder before quitting Tiles.")
        case Update.Problem.invalidApp, Update.Problem.invalidDownload, Update.Problem.invalidRelease:
            alert("Tiles couldn’t verify the update", "Nothing was installed. Try checking again later.")
        case is URLError:
            alert("Tiles couldn’t reach GitHub", "Check your connection and try again.")
        default:
            alert("Tiles couldn’t update", "Your current copy is still available. Try again later or download the disk image from GitHub.")
        }
    }

    @discardableResult
    private func alert(_ title: String, _ text: String, action: String? = nil) -> Bool {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = text
        if let action {
            alert.addButton(withTitle: action)
            alert.addButton(withTitle: "Later")
        }
        NSApp.activate()
        return alert.runModal() == .alertFirstButtonReturn
    }
}

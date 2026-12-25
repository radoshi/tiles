import AppKit

// Swift starts here. AppKit keeps the event loop running and calls the
// delegate when the app finishes launching. No timers or background polling.
let app = NSApplication.shared
let appDelegate = AppDelegate()
app.delegate = appDelegate
app.run()

// @MainActor keeps menu updates on the thread AppKit uses for the UI.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    // Keeping a reference to the status item keeps it in the menu bar.
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let message = NSMenuItem()
    private let access = NSMenuItem(title: "Window Access…", action: #selector(openAccess), keyEquivalent: "")
    private let reveal = NSMenuItem(title: "Show Tiles in Finder", action: #selector(showInFinder), keyEquivalent: "")
    private let dock = NSMenuItem(title: "Show in Dock", action: #selector(toggleDock), keyEquivalent: "")
    private var conflicts: [String] = []

    func applicationDidFinishLaunching(_ notification: Notification) {
        let menu = NSMenu()
        menu.addItem(message)
        for shortcut in Shortcut.all {
            // Each row holds the hardware key code in its integer tag.
            // #selector names the method AppKit will call on the target.
            let key = String(UnicodeScalar(shortcut.character)!)
            let row = menu.addItem(withTitle: shortcut.title, action: #selector(choose), keyEquivalent: key)
            row.keyEquivalentModifierMask = [.control, .option]
            row.tag = shortcut.code
            row.target = self
        }
        menu.addItem(.separator())
        menu.delegate = self
        access.target = self
        reveal.target = self
        menu.addItem(access)
        menu.addItem(reveal)
        dock.target = self
        menu.addItem(dock)
        menu.addItem(.separator())
        menu.addItem(withTitle: "Quit Tiles", action: #selector(NSApplication.terminate), keyEquivalent: "q")
        item.menu = menu

        if UserDefaults.standard.bool(forKey: "showInDock") {
            setDockVisible(true)
        }
        conflicts = Shortcut.register()
        updateAccess(prompt: true)
        showStatus()
    }

    // Menu clicks and keyboard presses take the same path from here.
    @objc private func choose(_ sender: NSMenuItem) {
        apply(sender.tag)
    }

    func apply(_ code: Int) {
        guard let shortcut = Shortcut.all.first(where: { $0.code == code }) else { return }
        do {
            try Window.tileFrontWindow(shortcut.tile)
            if access.state == .off { updateAccess(prompt: false) }
            showStatus()
        } catch Window.Problem.permission {
            showStatus("Permission needed • See Window Access…")
        } catch Window.Problem.noWindow {
            showStatus("No focused window")
        } catch Window.Problem.fullScreen {
            showStatus("Exit full screen to tile this window")
        } catch {
            showStatus("This window cannot be resized")
        }
    }

    // Show problems in the menu bar without stealing keyboard focus.
    private func showStatus(_ problem: String? = nil) {
        let conflict = conflicts.isEmpty ? nil : "Shortcuts in use: " + conflicts.joined(separator: ", ")
        let setup = access.state == .on ? nil : "Enable Tiles in Window Access…"
        let warning = problem ?? conflict ?? setup
        message.isHidden = warning == nil
        message.title = warning ?? ""
        item.button?.image = menuIcon(warning: warning != nil)
        item.button?.toolTip = warning ?? "Tiles"
    }

    // Recheck when opening the menu so the checkmark follows changes
    // in System Settings without running a background timer.
    func menuNeedsUpdate(_ menu: NSMenu) {
        let previous = access.state
        updateAccess(prompt: false)
        if previous != access.state { showStatus() }
    }

    private func updateAccess(prompt: Bool) {
        let allowed = Window.hasAccessToAllApps(prompt: prompt)
        access.state = allowed ? .on : .off
        reveal.isHidden = allowed
    }

    // AppKit calls a menu-bar-only app an accessory. Switching to a
    // regular app adds its icon to the Dock and the Command-Tab switcher.
    @objc private func toggleDock() {
        setDockVisible(dock.state == .off)
    }

    private func setDockVisible(_ visible: Bool) {
        guard NSApp.setActivationPolicy(visible ? .regular : .accessory) else { return }
        dock.state = visible ? .on : .off
        UserDefaults.standard.set(visible, forKey: "showInDock")
    }

    @objc private func openAccess() {
        // This anchor kept its old name when macOS renamed the pane to
        // System & App Protection Override. Only the user can approve access.
        let link = "x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension?Privacy_Accessibility"
        if let url = URL(string: link), NSWorkspace.shared.open(url) { return }

        // Settings links can change between macOS releases.
        NSWorkspace.shared.open(URL(fileURLWithPath: "/System/Applications/System Settings.app"))
        showStatus("Privacy & Security → System & App Protection Override")
    }

    @objc private func showInFinder() {
        NSWorkspace.shared.activateFileViewerSelecting([Bundle.main.bundleURL])
    }
}

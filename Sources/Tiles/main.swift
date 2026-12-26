import AppKit
import ServiceManagement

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
    private let login = NSMenuItem(title: "Launch at Login", action: #selector(toggleLogin), keyEquivalent: "")
    private let shortcuts = Shortcuts()
    private lazy var updates = UpdateMenu(shortcuts: shortcuts)
    private var rows: [Tile: NSMenuItem] = [:]
    private var editor: ShortcutWindow?
    private lazy var about = InfoWindow(accessItem: access)
    private lazy var welcome = InfoWindow(accessItem: access, preview: TilePreview(shortcuts: shortcuts))
    private var lastPlacement: Window.Placement?

    func applicationDidFinishLaunching(_ notification: Notification) {
        shortcuts.start()
        let menu = NSMenu()
        menu.addItem(message)
        for (index, tile) in Tile.allCases.enumerated() {
            // A menu click always identifies an action, even if the user
            // changed or cleared its keyboard shortcut.
            let row = menu.addItem(withTitle: tile.title, action: #selector(choose), keyEquivalent: "")
            row.tag = index
            row.target = self
            rows[tile] = row
        }
        menu.addItem(.separator())
        let edit = shortcuts.isListening ? #selector(editShortcuts) : nil
        menu.addItem(withTitle: "Keyboard Shortcuts…", action: edit, keyEquivalent: "").target = self
        menu.delegate = self
        access.target = self
        reveal.target = self
        menu.addItem(access)
        menu.addItem(reveal)
        dock.target = self
        menu.addItem(dock)
        login.target = self
        menu.addItem(login)
        menu.addItem(.separator())
        menu.addItem(withTitle: "Welcome to Tiles…", action: #selector(showWelcome), keyEquivalent: "").target = self
        menu.addItem(withTitle: "About Tiles…", action: #selector(showAbout), keyEquivalent: "").target = self
        updates.add(to: menu)
        menu.addItem(withTitle: "Quit Tiles", action: #selector(NSApplication.terminate), keyEquivalent: "q")
        item.menu = menu

        if UserDefaults.standard.bool(forKey: "showInDock") {
            setDockVisible(true)
        }
        // A first launch should never put a system alert in front of the
        // introduction. Existing users and people who chose Not Now skip it.
        updateAccess()
        refreshShortcuts()
        if access.state == .off && !UserDefaults.standard.bool(forKey: "hasSeenWelcome") {
            UserDefaults.standard.set(true, forKey: "hasSeenWelcome")
            showWelcome()
        }
    }

    // Don't interrupt the brief exchange of the two app bundles. The
    // updater requests termination itself once the new copy has launched.
    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        updates.installing ? .terminateCancel : .terminateNow
    }

    @objc private func showWelcome() {
        NSApp.activate()
        welcome.makeKeyAndOrderFront(nil)
    }

    @objc private func showAbout() {
        NSApp.activate()
        about.makeKeyAndOrderFront(nil)
    }

    @objc private func editShortcuts() {
        if editor == nil {
            editor = ShortcutWindow(shortcuts: shortcuts) { [weak self] in
                self?.refreshShortcuts()
            }
        }
        editor?.show()
    }

    private func refreshShortcuts() {
        for (tile, row) in rows {
            let shortcut = shortcuts.bindings[tile]
            row.keyEquivalent = shortcut?.character ?? ""
            row.keyEquivalentModifierMask = shortcut?.modifiers ?? []
        }
        showStatus()
    }

    @objc private func choose(_ sender: NSMenuItem) {
        apply(Tile.allCases[sender.tag])
    }

    func hotKeyPressed(_ id: UInt32) {
        guard let tile = shortcuts.owner(of: id) else { return }
        if let editor, editor.isKeyWindow {
            editor.accept(shortcuts.bindings[tile])
        } else {
            apply(tile)
        }
    }

    private func apply(_ tile: Tile) {
        // Practice inside the welcome window without touching another app.
        if let info = NSApp.keyWindow as? InfoWindow {
            info.preview?.apply(tile)
            return
        }
        if access.state == .off {
            updateAccess()
            guard access.state != .off else { return }
        }
        do {
            lastPlacement = try Window.tileFrontWindow(tile, after: lastPlacement)
            showStatus()
        } catch Window.Problem.permission {
            updateAccess()
            showStatus("Access denied for this app • See Window Access…")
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
        let conflicts = shortcuts.conflicts.map(\.title)
        let conflict = conflicts.isEmpty ? nil : "Shortcuts in use: " + conflicts.joined(separator: ", ")
        let setup = access.state == .off ? "Enable Tiles in Window Access…" : nil
        let startup = shortcuts.isListening ? nil : "Shortcuts failed to start • Restart Tiles"
        let warning = problem ?? startup ?? conflict ?? setup
        message.isHidden = warning == nil
        message.title = warning ?? ""
        item.button?.image = menuIcon(warning: warning != nil)
        item.button?.toolTip = warning ?? "Tiles"
    }

    // Someone can change either setting outside Tiles. Read the current
    // values whenever the menu opens, without running a background timer.
    func menuNeedsUpdate(_ menu: NSMenu) {
        let status = SMAppService.mainApp.status
        login.state = status == .enabled ? .on : .off
        login.title = status == .requiresApproval ? "Launch at Login (Needs Approval)…" : "Launch at Login"
        updateAccess()
    }

    // Also clear the menu warning when someone returns from System Settings.
    func applicationDidBecomeActive(_ notification: Notification) {
        updateAccess()
    }

    private func updateAccess(prompt: Bool = false) {
        let previous = access.state
        // AppKit draws a dash for selected apps and a checkmark for all.
        switch Window.access(prompt: prompt) {
        case .none:     access.state = .off
        case .selected: access.state = .mixed
        case .all:      access.state = .on
        }
        reveal.isHidden = access.state == .on
        if previous != access.state { showStatus() }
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

    // macOS owns this setting. Register Tiles itself only on a menu click.
    @objc private func toggleLogin() {
        let service = SMAppService.mainApp
        let status = service.status
        do {
            if status == .enabled {
                try service.unregister()
            } else if status != .requiresApproval {
                try service.register()
            }
        } catch {
            if service.status != .requiresApproval {
                showStatus("Couldn’t change Launch at Login • Check Login Items")
                return
            }
        }
        showStatus()
        if service.status == .requiresApproval {
            SMAppService.openSystemSettingsLoginItems()
        }
    }

    @objc private func openAccess() {
        // Only a deliberate click can ask macOS to list Tiles for approval.
        updateAccess(prompt: true)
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

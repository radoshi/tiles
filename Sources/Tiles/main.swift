import AppKit

// Swift starts here. AppKit keeps the event loop running and calls the
// delegate when the app finishes launching. No timers or background polling.
let app = NSApplication.shared
let appDelegate = AppDelegate()
app.delegate = appDelegate
app.run()

// @MainActor keeps menu updates on the thread AppKit uses for the UI.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    // Keeping a reference to the status item keeps it in the menu bar.
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let message = NSMenuItem()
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
        menu.addItem(withTitle: "Window Access…", action: #selector(showAccess), keyEquivalent: "").target = self
        menu.addItem(withTitle: "Quit Tiles", action: #selector(NSApplication.terminate), keyEquivalent: "q")
        item.menu = menu

        conflicts = Shortcut.register()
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
        let warning = problem ?? conflict
        message.isHidden = warning == nil
        message.title = warning ?? ""
        let symbol = warning == nil ? "rectangle.split.2x1" : "exclamationmark.triangle"
        item.button?.image = NSImage(systemSymbolName: symbol, accessibilityDescription: "Tiles")
        item.button?.toolTip = warning ?? "Tiles"
    }

    @objc private func showAccess() {
        let alert = NSAlert()
        alert.messageText = "Choose which apps Tiles can resize"
        alert.informativeText = """
        Go to System Settings → Privacy & Security → System & App Protection Override. Click +, add Tiles, then select Choose Apps.

        Pick the apps you want to tile. Switch back to one of their windows and try the shortcut again.
        """
        alert.addButton(withTitle: "Open System Settings")
        alert.addButton(withTitle: "Show Tiles in Finder")
        alert.addButton(withTitle: "Cancel")
        switch alert.runModal() {
        case .alertFirstButtonReturn:
            NSWorkspace.shared.open(URL(fileURLWithPath: "/System/Applications/System Settings.app"))
        case .alertSecondButtonReturn:
            NSWorkspace.shared.activateFileViewerSelecting([Bundle.main.bundleURL])
        default:
            break
        }
    }
}

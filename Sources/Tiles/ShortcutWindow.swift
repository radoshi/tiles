import AppKit
import Carbon.HIToolbox

// The window itself is the recorder. It receives ordinary key events only
// while focused, so recording needs no global keyboard monitor.
@MainActor
final class ShortcutWindow: NSWindow {
    private let shortcuts: Shortcuts
    private let onChange: () -> Void
    private let hint = NSTextField(wrappingLabelWithString: "")
    private var buttons: [Tile: NSButton] = [:]
    private(set) var recording: Tile?

    init(shortcuts: Shortcuts, onChange: @escaping () -> Void) {
        self.shortcuts = shortcuts
        self.onChange = onChange
        super.init(contentRect: .zero, styleMask: [.titled, .closable],
                   backing: .buffered, defer: false)
        title = "Keyboard Shortcuts"
        isReleasedWhenClosed = false
        buildControls()
        center()
        refresh()
    }

    private func buildControls() {
        let icons: [Tile: String] = [
            .left: "rectangle.lefthalf.filled", .right: "rectangle.righthalf.filled",
            .top: "rectangle.tophalf.filled", .bottom: "rectangle.bottomhalf.filled",
            .fill: "rectangle.inset.filled"
        ]
        let grid = NSGridView()
        grid.columnSpacing = 10
        grid.rowSpacing = 11
        for (index, tile) in Tile.allCases.enumerated() {
            let icon = NSImageView()
            icon.image = NSImage(systemSymbolName: icons[tile]!, accessibilityDescription: nil)
            icon.contentTintColor = .secondaryLabelColor
            icon.widthAnchor.constraint(equalToConstant: 18).isActive = true
            let button = NSButton(title: "", target: self, action: #selector(record))
            button.tag = index
            button.imagePosition = .imageLeading
            button.setAccessibilityLabel("Shortcut for \(tile.title)")
            button.widthAnchor.constraint(equalToConstant: 148).isActive = true
            buttons[tile] = button
            let label = NSTextField(labelWithString: tile.title)
            label.widthAnchor.constraint(equalToConstant: 168).isActive = true
            grid.addRow(with: [icon, label, button])
        }
        grid.yPlacement = .center

        let reset = NSButton(title: "Restore Defaults", target: self, action: #selector(resetAll))
        let done = NSButton(title: "Done", target: self, action: #selector(performClose))
        done.keyEquivalent = "\r"
        let footer = NSStackView(views: [reset, NSView(), done])
        footer.orientation = .horizontal
        let separator = NSBox()
        separator.boxType = .separator
        let content = NSStackView(views: [hint, grid, separator, footer])
        content.orientation = .vertical
        content.alignment = .leading
        content.spacing = 16
        content.edgeInsets = NSEdgeInsets(top: 18, left: 22, bottom: 18, right: 22)
        for view in [hint, separator, footer] {
            view.widthAnchor.constraint(equalTo: grid.widthAnchor).isActive = true
        }
        grid.widthAnchor.constraint(equalToConstant: 354).isActive = true
        hint.heightAnchor.constraint(equalToConstant: 38).isActive = true
        contentView = content
        setContentSize(content.fittingSize)
    }

    func show() {
        refresh()
        NSApp.activate()
        makeKeyAndOrderFront(nil)
    }

    @objc private func record(_ sender: NSButton) {
        let tile = Tile.allCases[sender.tag]
        recording = recording == tile ? nil : tile
        refresh()
    }

    // Capture Command combinations before AppKit tries menu commands.
    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        if recording != nil, event.type == .keyDown {
            capture(event)
            return true
        }
        return super.performKeyEquivalent(with: event)
    }

    override func sendEvent(_ event: NSEvent) {
        if recording != nil, event.type == .keyDown {
            capture(event)
        } else {
            super.sendEvent(event)
        }
    }

    private func capture(_ event: NSEvent) {
        guard !event.isARepeat else { return }
        let code = Int(event.keyCode)
        let flags = event.modifierFlags.intersection([.control, .option, .shift, .command])
        if flags.isEmpty {
            if code == kVK_Escape {
                recording = nil
                refresh()
                return
            }
            if code == kVK_Delete || code == kVK_ForwardDelete {
                accept(nil)
                return
            }
        }
        accept(Shortcut(event: event))
    }

    // Keys already claimed by Tiles arrive through Carbon instead of
    // sendEvent. They come here too, so duplicates get the same feedback.
    func accept(_ shortcut: Shortcut?) {
        guard let recording else { return }
        change { try shortcuts.set(shortcut, for: recording) }
    }

    @objc private func resetAll() {
        recording = nil
        change { try shortcuts.restoreDefaults() }
    }

    private func change(_ operation: () throws -> Void) {
        do {
            try operation()
            recording = nil
            onChange()
            refresh()
        } catch Shortcuts.Problem.invalid {
            refresh(error: "Include Control, Option or Command, or use a function key.")
        } catch Shortcuts.Problem.duplicate(let other) {
            refresh(error: "Already used by \(other.title). Choose another shortcut or press Esc.")
        } catch Shortcuts.Problem.unavailable(let tile) {
            refresh(error: "macOS couldn’t reserve that shortcut for \(tile.title). Your settings are unchanged.")
        } catch {
            refresh(error: "Couldn’t save shortcuts. Your settings are unchanged.")
        }
    }

    private func refresh(error: String? = nil) {
        let conflicts = shortcuts.conflicts
        for (tile, button) in buttons {
            let active = tile == recording
            button.title = active ? "Press keys…" : shortcuts.bindings[tile]?.label ?? "Set Shortcut"
            button.bezelColor = active ? .controlAccentColor : nil
            let unavailable = conflicts.contains(tile) && !active
            button.image = unavailable ? NSImage(systemSymbolName: "exclamationmark.triangle",
                                                accessibilityDescription: "Unavailable") : nil
        }
        hint.textColor = error == nil ? .secondaryLabelColor : .systemRed
        if let error {
            hint.stringValue = error
        } else if recording != nil {
            hint.stringValue = "Press a combination with ⌃, ⌥ or ⌘, or a function key.\nEsc cancels. Delete clears the shortcut."
        } else if !conflicts.isEmpty {
            hint.stringValue = "A warning marks an unavailable shortcut. Click it to change it or retry."
        } else {
            hint.stringValue = "Click a shortcut, then press a new key combination. Changes take effect immediately."
        }
    }

    override func resignKey() {
        recording = nil
        refresh()
        super.resignKey()
    }
}

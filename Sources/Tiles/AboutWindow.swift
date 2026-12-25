import AppKit

// The menu bar app keeps one About window and reuses it after closing.
@MainActor
final class AboutWindow: NSWindow {
    private let width: CGFloat = 376
    private let scope = NSTextField(labelWithString: "")

    init(accessItem: NSMenuItem) {
        super.init(contentRect: .zero, styleMask: [.titled, .closable, .fullSizeContentView],
                   backing: .buffered, defer: false)
        title = "About Tiles"
        titleVisibility = .hidden
        titlebarAppearsTransparent = true
        isMovableByWindowBackground = true
        isReleasedWhenClosed = false
        let close = standardWindowButton(.closeButton)
        close?.keyEquivalent = "w"
        close?.keyEquivalentModifierMask = .command

        let windows = row("macwindow", .systemOrange, "Window access",
            "Tiles uses Accessibility to move and resize the focused window. It never takes screenshots or reads window titles or contents.", status: scope)
        let keys = row("keyboard", .systemTeal, "Keyboard shortcuts",
            "macOS tells Tiles when you press a shortcut. Tiles doesn’t log what you type.")
        let privacy = row("lock.shield", .systemBlue, "On this Mac",
            "Your shortcuts and Dock preference stay on this Mac. Tiles sends no data and collects no analytics.")

        let credit = NSTextField(labelWithString: "© 2026 Rushabh Doshi  ·  Built with Astra  ·  BSD 2-Clause")
        credit.font = .systemFont(ofSize: 12)
        credit.textColor = .secondaryLabelColor
        let actions = makeActions(accessItem)
        let rule = NSBox()
        rule.boxType = .separator
        for view in [windows, keys, privacy, rule, actions] {
            view.widthAnchor.constraint(equalToConstant: width).isActive = true
        }
        let content = NSStackView(views: [makeHeader(), windows, keys, privacy, rule, credit, actions])
        content.orientation = .vertical
        content.alignment = .centerX
        content.spacing = 18
        content.edgeInsets = NSEdgeInsets(top: 24, left: 28, bottom: 22, right: 28)
        contentView = content
        setContentSize(content.fittingSize)
        center()
    }

    // Read the icon and version from the running app, so the panel
    // follows each new build without a second version number to edit.
    private func makeHeader() -> NSStackView {
        let icon = NSImageView(image: NSApp.applicationIconImage)
        icon.imageScaling = .scaleProportionallyUpOrDown
        icon.widthAnchor.constraint(equalToConstant: 80).isActive = true
        icon.heightAnchor.constraint(equalToConstant: 80).isActive = true
        let name = NSTextField(labelWithString: "Tiles")
        name.font = .systemFont(ofSize: 28, weight: .bold)
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "–"
        let build = info?["CFBundleVersion"] as? String ?? "–"
        let release = NSTextField(labelWithString: "Version \(version) · Build \(build)")
        release.textColor = .secondaryLabelColor
        let identity = NSStackView(views: [name, release])
        identity.orientation = .vertical
        identity.alignment = .leading
        identity.setHuggingPriority(.required, for: .vertical)
        identity.spacing = 2
        let header = NSStackView(views: [icon, identity])
        header.spacing = 14
        header.setHuggingPriority(.required, for: .horizontal)
        return header
    }

    private func row(_ symbol: String, _ color: NSColor, _ heading: String, _ detail: String,
                     status: NSTextField? = nil) -> NSStackView {
        let textWidth = width - 24 - 12  // Leave room for the symbol and its gap.
        let image = NSImageView()
        image.image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil)
        image.symbolConfiguration = .init(pointSize: 18, weight: .medium)
        image.contentTintColor = color
        image.widthAnchor.constraint(equalToConstant: 24).isActive = true
        let label = NSTextField(labelWithString: heading)
        label.font = .systemFont(ofSize: 14, weight: .semibold)
        let line = NSStackView(views: [label, NSView()])
        line.widthAnchor.constraint(equalToConstant: textWidth).isActive = true
        if let status {
            status.font = .systemFont(ofSize: 12)
            status.textColor = .secondaryLabelColor
            line.addArrangedSubview(status)
        }
        let body = NSTextField(wrappingLabelWithString: detail)
        body.textColor = .secondaryLabelColor
        body.preferredMaxLayoutWidth = textWidth
        let text = NSStackView(views: [line, body])
        text.orientation = .vertical
        text.alignment = .leading
        text.spacing = 4
        let group = NSStackView(views: [image, text])
        group.alignment = .top
        group.spacing = 12
        return group
    }

    private func makeActions(_ accessItem: NSMenuItem) -> NSStackView {
        let source = NSButton(title: "View Source", target: self, action: #selector(openSource))
        source.image = NSImage(systemSymbolName: "arrow.up.right", accessibilityDescription: nil)
        source.imagePosition = .imageTrailing
        source.toolTip = "Open the Tiles source code on GitHub"
        // Use the same System Settings action as the menu.
        let access = NSButton(title: accessItem.title, target: accessItem.target, action: accessItem.action)
        let done = NSButton(title: "Done", target: self, action: #selector(performClose))
        done.keyEquivalent = "\r"
        return NSStackView(views: [source, access, NSView(), done])
    }

    // Refresh after a trip to System Settings. Reading the status never
    // asks for permission or reads a window in another app.
    override func becomeKey() {
        super.becomeKey()
        switch Window.access(prompt: false) {
        case .none:     scope.stringValue = "Off"
        case .selected: scope.stringValue = "Selected apps"
        case .all:      scope.stringValue = "All apps"
        }
    }

    override func keyDown(with event: NSEvent) {
        if event.characters == "\u{1B}" { performClose(nil) } // Escape
        else { super.keyDown(with: event) }
    }

    @objc private func openSource() {
        if let url = URL(string: "https://github.com/radoshi/tiles/tree/main/Sources/Tiles") {
            NSWorkspace.shared.open(url)
        }
    }
}

import AppKit

// Welcome and About share the same native window. Only Welcome has a
// miniature desktop, so people can try tiling before granting any access.
@MainActor
final class InfoWindow: NSWindow {
    let preview: TilePreview?
    private let width: CGFloat = 376
    private let scope = NSTextField(labelWithString: "")
    private let accessButton: NSButton
    private let done = NSButton(title: "Done", target: nil, action: #selector(performClose))
    private let accessHelp = NSTextField(wrappingLabelWithString: "")
    private let setup = "To move and resize windows, turn on Tiles in System Settings. Use “Choose Apps” to limit access, or review the warning for all apps."

    init(accessItem: NSMenuItem, preview: TilePreview? = nil) {
        self.preview = preview
        // Reuse the menu action. This is the only button that requests access.
        accessButton = NSButton(title: accessItem.title, target: accessItem.target, action: accessItem.action)
        super.init(contentRect: .zero, styleMask: [.titled, .closable, .fullSizeContentView],
                   backing: .buffered, defer: false)
        title = preview == nil ? "About Tiles" : "Welcome to Tiles"
        titleVisibility = .hidden
        titlebarAppearsTransparent = true
        isMovableByWindowBackground = true
        isReleasedWhenClosed = false
        let close = standardWindowButton(.closeButton)
        close?.keyEquivalent = "w"
        close?.keyEquivalentModifierMask = .command

        let about = "Tiles uses Accessibility to move and resize the focused window. It never takes screenshots or reads window titles or contents."
        let accessRow = row("macwindow", .systemOrange, "Window access", preview == nil ? about : setup, status: scope)
        var rows: [NSView] = []
        if let preview {
            rows.append(preview)
            rows.append(accessRow)
            rows.append(row("lock.shield", .systemTeal, "What the warning means",
                "macOS describes what full access allows. Tiles doesn’t read window contents, take screenshots or log your typing."))
        } else {
            rows.append(accessRow)
            rows.append(row("keyboard", .systemTeal, "Keyboard shortcuts",
                "macOS tells Tiles when you press a shortcut. Tiles doesn’t log what you type."))
            rows.append(row("lock.shield", .systemBlue, "On this Mac",
                "Your settings stay on this Mac. Tiles contacts GitHub only when you check for or download updates. No analytics."))
        }
        let rule = NSBox()
        rule.boxType = .separator
        rows.append(rule)
        if preview == nil {
            let credit = NSTextField(labelWithString: "© 2026 Rushabh Doshi  ·  Built with Astra  ·  BSD 2-Clause")
            credit.font = .systemFont(ofSize: 12)
            credit.textColor = .secondaryLabelColor
            credit.alignment = .center
            rows.append(credit)
        }
        rows.append(makeActions())
        for view in rows {
            view.widthAnchor.constraint(equalToConstant: width).isActive = true
        }
        let content = NSStackView(views: [makeHeader()] + rows)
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
        let name = NSTextField(labelWithString: preview == nil ? "Tiles" : title)
        name.font = .systemFont(ofSize: preview == nil ? 28 : 25, weight: .bold)
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "–"
        let build = info?["CFBundleVersion"] as? String ?? "–"
        let subtitle = preview == nil ? "Version \(version) · Build \(build)" : "Arrange windows from your menu bar."
        let release = NSTextField(labelWithString: subtitle)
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
        let body = status == nil ? NSTextField(wrappingLabelWithString: "") : accessHelp
        body.stringValue = detail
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

    private func makeActions() -> NSStackView {
        let source = NSButton(title: "View Source", target: self, action: #selector(openSource))
        source.image = NSImage(systemSymbolName: "arrow.up.right", accessibilityDescription: nil)
        source.imagePosition = .imageTrailing
        source.toolTip = "Open the Tiles source code on GitHub"
        done.target = self
        if preview != nil {
            done.title = "Not Now"
            accessButton.title = "Open Settings…"
            accessButton.keyEquivalent = "\r"
            return NSStackView(views: [source, NSView(), done, accessButton])
        }
        done.keyEquivalent = "\r"
        return NSStackView(views: [source, accessButton, NSView(), done])
    }

    // Refresh after a trip to System Settings. Reading the status never
    // asks for permission or reads a window in another app.
    override func becomeKey() {
        super.becomeKey()
        let access = Window.access()
        switch access {
        case .none:     scope.stringValue = "Off"
        case .selected: scope.stringValue = "Selected apps"
        case .all:      scope.stringValue = "All apps"
        }
        guard let preview else { return }
        preview.refreshHint()
        let ready = access != .none
        done.title = ready ? "Done" : "Not Now"
        done.keyEquivalent = ready ? "\r" : ""
        accessButton.keyEquivalent = ready ? "" : "\r"
        accessButton.isHidden = ready
        accessHelp.stringValue = ready
            ? "You’re ready to tile. Switch to an app you allowed and try a shortcut. You can change access anytime from the Tiles menu."
            : setup
        if let contentView { setContentSize(contentView.fittingSize) }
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

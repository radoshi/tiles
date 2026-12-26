import AppKit

// A tiny desktop for trying the real layout rules. Its "window" is just a
// rectangle, so the preview doesn't need permission to control another app.
@MainActor
final class TilePreview: NSStackView {
    private let shortcuts: Shortcuts
    private let hint = NSTextField(wrappingLabelWithString: "")
    private let screen = NSImageView()
    private let keys: [(Tile, String)] = [(.left, "←"), (.top, "↑"), (.bottom, "↓"), (.right, "→"), (.fill, "↩")]
    private var layout = Layout()
    private var frameInPreview = CGRect(x: 30, y: 20, width: 96, height: 60)

    init(shortcuts: Shortcuts) {
        self.shortcuts = shortcuts
        super.init(frame: .zero)
        let heading = NSTextField(labelWithString: "Try a corner")
        heading.font = .systemFont(ofSize: 14, weight: .semibold)
        hint.textColor = .secondaryLabelColor
        hint.preferredMaxLayoutWidth = 202
        refreshHint()

        let buttons = NSStackView()
        buttons.spacing = 5
        for (index, key) in keys.enumerated() {
            let (tile, symbol) = key
            let button = NSButton(title: symbol, target: self, action: #selector(tryButton))
            button.tag = index
            button.toolTip = tile.title
            button.setAccessibilityLabel("Preview \(tile.title)")
            button.widthAnchor.constraint(equalToConstant: 36).isActive = true
            buttons.addArrangedSubview(button)
        }
        let text = NSStackView(views: [heading, hint, buttons])
        text.orientation = .vertical
        text.alignment = .leading
        text.spacing = 6
        spacing = 18
        addArrangedSubview(screen)
        addArrangedSubview(text)
        drawScreen()
    }

    required init?(coder: NSCoder) { fatalError("Tiles builds this view in code") }

    func refreshHint() {
        if shortcuts.isListening, shortcuts.conflicts.isEmpty,
           let left = shortcuts.bindings[.left], let up = shortcuts.bindings[.top] {
            if left == Shortcut.defaults[.left], up == Shortcut.defaults[.top] {
                hint.stringValue = "Hold Control and Option.\nPress ←, then ↑."
            } else {
                hint.stringValue = "Press \(left.label), then \(up.label) to try your shortcuts here."
            }
        } else {
            hint.stringValue = "Click ←, then ↑ to try a corner. Click ↩ to fill."
        }
    }

    @objc private func tryButton(_ sender: NSButton) {
        apply(keys[sender.tag].0)
    }

    func apply(_ tile: Tile) {
        let desktop = CGRect(x: 4, y: 4, width: 148, height: 92)
        frameInPreview = layout.apply(tile, to: frameInPreview, in: desktop)
        drawScreen()
    }

    private func drawScreen() {
        // Draw from the top left, just like the coordinates in Layout.
        let window = frameInPreview.insetBy(dx: 2, dy: 2)
        screen.image = NSImage(size: NSSize(width: 156, height: 100), flipped: true) { bounds in
            let desktop = NSBezierPath(roundedRect: bounds, xRadius: 10, yRadius: 10)
            NSGradient(starting: .init(srgbRed: 0.29, green: 0.25, blue: 0.91, alpha: 1),
                       ending: .init(srgbRed: 0.18, green: 0.86, blue: 0.81, alpha: 1))?
                .draw(in: desktop, angle: 35)
            NSColor.white.setFill()
            NSBezierPath(roundedRect: window, xRadius: 5, yRadius: 5).fill()
            for (i, color) in [NSColor.systemRed, .systemOrange, .systemGreen].enumerated() {
                color.setFill()
                NSBezierPath(ovalIn: CGRect(x: window.minX + 5 + CGFloat(i * 6),
                                             y: window.minY + 5, width: 4, height: 4)).fill()
            }
            return true
        }
    }
}

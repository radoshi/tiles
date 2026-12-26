import AppKit

// The menu bar has about 18 points to work with. Keep the three panes
// and the T-shaped gap from the app icon, and let macOS choose the color.
func menuIcon(warning: Bool) -> NSImage {
    let image = NSImage(size: NSSize(width: 18, height: 16), flipped: true) { _ in
        // "flipped" puts (0, 0) at the top left. The two-point gaps
        // stay crisp at both standard and Retina resolutions.
        let panes = NSBezierPath()
        panes.appendRoundedRect(NSRect(x: 0, y: 0, width: 18, height: 6), xRadius: 1, yRadius: 1)
        panes.appendRoundedRect(NSRect(x: 0, y: 8, width: 8, height: 8), xRadius: 1, yRadius: 1)
        panes.appendRoundedRect(NSRect(x: 10, y: 8, width: 8, height: 8), xRadius: 1, yRadius: 1)

        if warning {
            // Even-odd fill cuts an exclamation mark out of the last pane.
            panes.windingRule = .evenOdd
            panes.appendRoundedRect(NSRect(x: 13, y: 9, width: 2, height: 3), xRadius: 0.75, yRadius: 0.75)
            panes.appendOval(in: NSRect(x: 13, y: 13, width: 2, height: 2))
        }
        NSColor.black.setFill()
        panes.fill()
        return true
    }
    image.isTemplate = true
    image.accessibilityDescription = warning ? "Tiles needs attention" : "Tiles"
    return image
}

import AppKit
// The older AX header declares its prompt key as a mutable C variable.
@preconcurrency import ApplicationServices

// AX is Apple's abbreviation for Accessibility. An AXUIElement is a handle
// to something owned by another process, like an app or one of its windows.
// Each read or write below sends a message to that process.
struct Window {
    let element: AXUIElement

    // Remember just the last horizontal command. A full-width window
    // alone can't tell us whether the user pressed Left, Right or Fill.
    struct Placement {
        let element: AXUIElement
        let tile: Tile
        let width: TileWidth
        let area: CGRect
        let frame: CGRect
    }

    enum Problem: Error {
        case permission, noWindow, fullScreen, cannotResize
    }

    enum Access { case none, selected, all }

    // The first check is true even for one allowed app. Ask separately
    // about all apps, respecting a user's choice to limit access at launch.
    @MainActor
    static func access(prompt: Bool) -> Access {
        let hasAccess = AXIsProcessTrusted()
        let options: [String: Any] = [
            kAXTrustedCheckOptionTargetBundleIdentifier as String: kAXTrustedCheckTargetAllApplications,
            kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: prompt && !hasAccess
        ]
        if AXIsProcessTrustedWithOptions(options as CFDictionary) { return .all }
        return hasAccess ? .selected : .none
    }

    // Only touch the window in front. macOS checks permission on each
    // read and write, so we don't need a list of approved apps.
    @MainActor
    static func tileFrontWindow(_ tile: Tile, after previous: Placement?) throws -> Placement? {
        guard let app = NSWorkspace.shared.frontmostApplication,
              app.processIdentifier != ProcessInfo.processInfo.processIdentifier
        else { throw Problem.noWindow }

        let application = AXUIElementCreateApplication(app.processIdentifier)
        let window = try focused(in: application)
        let displays = NSScreen.screens.map {
            Display(frame: $0.frame, visibleFrame: $0.visibleFrame)
        }
        return try window.move(to: tile, on: displays, after: previous)
    }

    static func focused(in application: AXUIElement) throws -> Window {
        let value = try read(kAXFocusedWindowAttribute, from: application)
        // The C API returns a generic object. Check its type before telling
        // Swift to treat it as a window handle with "as!".
        guard CFGetTypeID(value) == AXUIElementGetTypeID() else { throw Problem.noWindow }
        return Window(element: value as! AXUIElement)
    }

    func move(to tile: Tile, on displays: [Display], after previous: Placement?) throws -> Placement? {
        // A window in macOS full screen lives in its own Space. Leave it alone.
        if let fullScreen = try? Self.read("AXFullScreen", from: element),
           fullScreen as? Bool == true {
            throw Problem.fullScreen
        }

        let current = try frame()
        guard let area = Display.usableArea(for: current, on: displays) else {
            throw Problem.noWindow
        }
        // Compare the underlying window handles, not the app name. Two
        // windows from the same app can sit at exactly the same position.
        var width = TileWidth.half
        if let previous, CFEqual(previous.element, element),
           previous.tile == tile, previous.area == area, previous.frame == current {
            width = previous.width.next
        }

        let target = tile.frame(in: area, width: width)
        if target != current { try setFrame(target, from: current) }
        if tile == .top || tile == .fill { return nil }

        // Apps can snap to text columns or enforce a minimum size. Align
        // the chosen edge using the size the app actually accepted. If it
        // can't fit at all, keep the top left corner within reach.
        var actual = target == current ? current : try frame()
        var aligned = actual
        if tile == .right { aligned.origin.x = max(area.minX, area.maxX - actual.width) }
        if tile == .bottom { aligned.origin.y = max(area.minY, area.maxY - actual.height) }
        if aligned != actual {
            try setFrame(aligned, from: actual)
            actual = try frame()
        }
        if tile == .bottom { return nil }
        return Placement(element: element, tile: tile, width: width, area: area, frame: actual)
    }

    private func setFrame(_ target: CGRect, from current: CGRect) throws {
        // AX sets the size and the position separately. Shrink before
        // sliding right or down, or macOS may keep a large window on screen
        // by clamping its position. Reapply the size after moving in case
        // the old position prevented the window from growing.
        var size = target.size
        var origin = target.origin
        guard let newSize = AXValueCreate(.cgSize, &size),
              let newPosition = AXValueCreate(.cgPoint, &origin)
        else { throw Problem.cannotResize }

        if current.size != size { try write(kAXSizeAttribute, newSize) }
        if current.origin != origin {
            try write(kAXPositionAttribute, newPosition)
            if current.size != size { try write(kAXSizeAttribute, newSize) }
        }
    }

    func frame() throws -> CGRect {
        let position = try Self.read(kAXPositionAttribute, from: element)
        let size = try Self.read(kAXSizeAttribute, from: element)
        // AX stores points and sizes in little boxes called AXValues.
        // An ampersand gives the C function a place to put the result.
        var origin = CGPoint.zero
        var dimensions = CGSize.zero
        guard CFGetTypeID(position) == AXValueGetTypeID(),
              CFGetTypeID(size) == AXValueGetTypeID(),
              AXValueGetValue(position as! AXValue, .cgPoint, &origin),
              AXValueGetValue(size as! AXValue, .cgSize, &dimensions)
        else { throw Problem.noWindow }
        return CGRect(origin: origin, size: dimensions)
    }

    private static func read(_ attribute: String, from object: AXUIElement) throws -> CFTypeRef {
        var value: CFTypeRef?
        let result = AXUIElementCopyAttributeValue(object, attribute as CFString, &value)
        if result == .apiDisabled { throw Problem.permission }
        guard result == .success, let value else { throw Problem.noWindow }
        return value
    }

    private func write(_ attribute: String, _ value: AXValue) throws {
        let result = AXUIElementSetAttributeValue(element, attribute as CFString, value)
        if result == .apiDisabled { throw Problem.permission }
        guard result == .success else { throw Problem.cannotResize }
    }
}

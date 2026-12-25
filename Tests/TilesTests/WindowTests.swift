import AppKit
import Testing
@testable import Tiles

// Exercise the real Accessibility calls without requesting control of any
// other app. This test runs in a logged-in Mac desktop session.
@Test @MainActor
func tileOurOwnWindow() throws {
    // Finish launching so AppKit serves Accessibility requests in the test runner.
    NSApplication.shared.setActivationPolicy(.accessory)
    NSApplication.shared.finishLaunching()
    let testWindow = NSWindow(
        contentRect: CGRect(x: 100, y: 100, width: 600, height: 400),
        styleMask: [.titled, .resizable], backing: .buffered, defer: false
    )
    testWindow.alphaValue = 0
    testWindow.animationBehavior = .none
    testWindow.orderFront(nil)
    let initialFrame = testWindow.frame
    defer { testWindow.orderOut(nil) }

    // Ask the test process for its own window. An invisible window can be
    // resized without taking keyboard focus away from your work.
    let app = AXUIElementCreateApplication(getpid())
    func testWindows() throws -> [AXUIElement] {
        var value: CFTypeRef?
        let result = AXUIElementCopyAttributeValue(app, kAXWindowsAttribute as CFString, &value)
        try #require(result == .success)
        return try #require(value as? [AXUIElement])
    }
    let handles = try testWindows()
    let window = Window(element: try #require(handles.first))
    let screens = NSScreen.screens.map { Display(frame: $0.frame, visibleFrame: $0.visibleFrame) }
    let initial = try window.frame()
    let area = try #require(Display.usableArea(for: initial, on: screens))

    var previous: Window.Placement?
    var selected = window.element
    // Use a fresh AX handle for every press, just like a global shortcut.
    func press(_ tile: Tile, expecting fraction: TileFraction = .half, in bounds: CGRect? = nil) throws {
        let handle = try testWindows().first { CFEqual($0, selected) }
        let focused = Window(element: try #require(handle))
        previous = try focused.move(to: tile, on: screens, after: previous)
        let actual = try focused.frame()
        #expect(actual == tile.frame(in: bounds ?? area, fraction: fraction))
    }

    for edge in [Tile.top, .bottom, .left, .right] {
        try press(.fill)
        let cycle: [TileFraction] = edge.isHorizontal
            ? [.half, .third, .full, .twoThirds, .half]
            : [.half, .full, .half]
        for fraction in cycle { try press(edge, expecting: fraction) }
    }

    // Changing direction at full width starts the other edge at half.
    try press(.left)
    try press(.left, expecting: .third)
    try press(.left, expecting: .full)
    try press(.right)

    // This window can fit a half but can't shrink to a third.
    testWindow.minSize.width = floor(area.width * 0.45)
    previous = try window.move(to: .right, on: screens, after: previous)
    let constrained = try window.frame()
    #expect(constrained.width == testWindow.minSize.width)
    #expect(constrained.maxX == area.maxX)
    testWindow.minSize.width = 0
    try press(.right, expecting: .full)

    // Fill leaves the frame unchanged but must reset the cycle.
    try press(.fill)
    #expect(previous == nil)
    try press(.right)
    try press(.fill)

    // Combine arrows in either order. Each cycle picks up where it left off.
    try press(.left)
    try press(.top, in: Tile.left.frame(in: area))
    try press(.left, expecting: .third, in: Tile.top.frame(in: area))
    try press(.top, expecting: .full, in: Tile.left.frame(in: area, fraction: .third))
    try press(.fill)
    try press(.bottom)
    try press(.right, in: Tile.bottom.frame(in: area))

    testWindow.setFrame(initialFrame, display: false)
    try press(.left)

    // A second window in the same app starts at half even if its frame
    // happens to match the last placement of the first window.
    let second = NSWindow(contentRect: initialFrame, styleMask: [.titled, .resizable],
                          backing: .buffered, defer: false)
    second.alphaValue = 0
    second.animationBehavior = .none
    second.setFrame(testWindow.frame, display: false)
    second.orderFront(nil)
    defer { second.orderOut(nil) }
    let other = try testWindows().first { !CFEqual($0, window.element) }
    selected = try #require(other)
    try press(.left)
    try press(.left, expecting: .third)
    #expect(try window.frame() == Tile.left.frame(in: area))
}

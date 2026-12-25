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
    defer { testWindow.orderOut(nil) }

    // Ask the test process for its own window. An invisible window can be
    // resized without taking keyboard focus away from your work.
    let app = AXUIElementCreateApplication(getpid())
    var value: CFTypeRef?
    let result = AXUIElementCopyAttributeValue(app, kAXWindowsAttribute as CFString, &value)
    try #require(result == .success)
    let windows = try #require(value as? [AXUIElement])
    let window = Window(element: try #require(windows.first))
    let screens = NSScreen.screens.map { Display(frame: $0.frame, visibleFrame: $0.visibleFrame) }
    let initial = try window.frame()
    let area = try #require(Display.usableArea(for: initial, on: screens))

    for tile in [Tile.right, .fill, .bottom, .left, .top, .right, .bottom, .fill, .fill] {
        try window.move(to: tile, on: screens)
        let actual = try window.frame()
        #expect(actual == tile.frame(in: area))
    }
}

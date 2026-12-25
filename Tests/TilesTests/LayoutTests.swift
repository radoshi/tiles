import Foundation
import Testing
@testable import Tiles

// The Dock is on the left. The menu bar is 32 points tall.
private let primary = Display(
    frame: CGRect(x: 0, y: 0, width: 1500, height: 1000),
    visibleFrame: CGRect(x: 60, y: 0, width: 1440, height: 968)
)

@Test func fiveShortcuts() throws {
    let window = CGRect(x: 200, y: 50, width: 800, height: 600)
    let area = try #require(Display.usableArea(for: window, on: [primary]))
    // A floating window starts at a full-height or full-width half.
    var layout = Layout()
    #expect(layout.apply(.left, to: window, in: area) == CGRect(x: 60, y: 32, width: 720, height: 968))
    #expect(Tile.right.frame(in: area) == CGRect(x: 780, y: 32, width: 720, height: 968))
    layout = Layout()
    #expect(layout.apply(.top, to: window, in: area) == CGRect(x: 60, y: 32, width: 1440, height: 484))
    #expect(Tile.bottom.frame(in: area) == CGRect(x: 60, y: 516, width: 1440, height: 484))
    #expect(Tile.fill.frame(in: area) == CGRect(x: 60, y: 32, width: 1440, height: 968))
}

@Test func oddDimensionsLeaveNoGap() {
    let area = CGRect(x: -1501, y: 25, width: 1501, height: 927)
    let left = Tile.left.frame(in: area)
    let right = Tile.right.frame(in: area)
    let top = Tile.top.frame(in: area)
    let bottom = Tile.bottom.frame(in: area)
    #expect(left.width == 750 && right.width == 751)
    #expect(left.maxX == right.minX && left.union(right) == area)
    #expect(top.height == 463 && bottom.height == 464)
    #expect(top.maxY == bottom.minY && top.union(bottom) == area)

    // Recognize a tile even with no history. Moving it a few points should
    // turn it back into a floating window.
    var layout = Layout()
    #expect(layout.apply(.bottom, to: right, in: area) == right.intersection(bottom))
    layout = Layout()
    #expect(layout.apply(.bottom, to: right.offsetBy(dx: -5, dy: 0), in: area) == bottom)
}

@Test func straddlingWindowStaysOnTheDisplayWithMoreOfIt() {
    let left = Display(
        frame: CGRect(x: -1800, y: -200, width: 1800, height: 1200),
        visibleFrame: CGRect(x: -1800, y: -150, width: 1800, height: 1120)
    )
    let displays = [primary, left]
    let window = CGRect(x: -600, y: 100, width: 800, height: 700)
    #expect(Display.usableArea(for: window, on: displays) ==
            CGRect(x: -1800, y: 30, width: 1800, height: 1120))
    #expect(Display.usableArea(for: window.offsetBy(dx: 500, dy: 0), on: displays) ==
            CGRect(x: 60, y: 32, width: 1440, height: 968))
}

@Test func repeatedCommandsStayOnUpperDisplay() throws {
    let upper = Display(
        frame: CGRect(x: 0, y: 1000, width: 1920, height: 1080),
        visibleFrame: CGRect(x: 0, y: 1000, width: 1920, height: 1050)
    )
    var window = CGRect(x: 100, y: -800, width: 600, height: 600)
    for tile in [Tile.left, .top, .right, .bottom, .fill, .fill] {
        let area = try #require(Display.usableArea(for: window, on: [primary, upper]))
        window = tile.frame(in: area)
        #expect(window.maxY <= 0)
    }
    #expect(window == CGRect(x: 0, y: -1050, width: 1920, height: 1050))
}

@Test func noDisplaysDuringReconfiguration() {
    #expect(Display.usableArea(for: .zero, on: []) == nil)
}

@Test func cycleIndependentlyOnBothAxes() {
    let area = CGRect(x: -1210, y: 32, width: 1200, height: 900)
    var layout = Layout()
    var window = area
    for (width, height) in [(600, 450), (400, 300), (1200, 900), (800, 600), (600, 450)] {
        let oldHeight = window.height
        window = layout.apply(.right, to: window, in: area)
        #expect(window.width == CGFloat(width) && window.height == oldHeight)
        window = layout.apply(.bottom, to: window, in: area)
        #expect(window.width == CGFloat(width) && window.height == CGFloat(height))
        #expect(window.maxX == area.maxX && window.maxY == area.maxY)
    }
}

@Test func complementaryThirdsFitUnevenDisplays() {
    for length: CGFloat in [1440, 1441, 1442] {
        let area = CGRect(x: 46, y: -1200, width: length, height: 1200)
        for fraction in [TileFraction.third, .twoThirds] {
            let left = Tile.left.frame(in: area, fraction: fraction)
            let right = Tile.right.frame(in: area, fraction: fraction == .third ? .twoThirds : .third)
            #expect(left.maxX == right.minX)
            #expect(left.union(right) == area)
        }
    }
}

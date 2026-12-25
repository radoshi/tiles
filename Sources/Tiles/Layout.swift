import CoreGraphics

enum TileFraction {
    case half, third, full, twoThirds

    // Use the same lists to cycle a window and to recognize existing tiles.
    static let widths: [TileFraction] = [.half, .third, .full, .twoThirds]
    static let heights: [TileFraction] = [.half, .full]

    // Split on whole points. The right or bottom half gets any odd point,
    // and a third plus the opposite two thirds always fit together.
    func length(of total: CGFloat, fromEnd: Bool) -> CGFloat {
        switch self {
        case .half:      fromEnd ? total - floor(total / 2) : floor(total / 2)
        case .third:     floor(total / 3)
        case .full:      total
        case .twoThirds: total - floor(total / 3)
        }
    }
}

enum Tile: String, CaseIterable, Codable {
    case left, right, top, bottom, fill

    var isHorizontal: Bool { self == .left || self == .right }

    // Accessibility measures from the top left, so the bottom is maxY.
    func frame(in area: CGRect, fraction: TileFraction = .half) -> CGRect {
        let edge: CGRectEdge
        switch self {
        case .left:   edge = .minXEdge
        case .right:  edge = .maxXEdge
        case .top:    edge = .minYEdge
        case .bottom: edge = .maxYEdge
        case .fill:   return area
        }
        let total = isHorizontal ? area.width : area.height
        let length = fraction.length(of: total, fromEnd: self == .right || self == .bottom)
        return area.divided(atDistance: length, from: edge).slice
    }
}

// A horizontal press leaves the vertical cycle alone, and vice versa.
// Remembering the edge matters even when a cycle reaches full size.
struct Layout {
    private var horizontal: (edge: Tile, step: Int)?
    private var vertical: (edge: Tile, step: Int)?

    // "mutating" lets this method remember the next step in each cycle.
    mutating func apply(_ tile: Tile, to window: CGRect, in area: CGRect) -> CGRect {
        if tile == .fill {
            self = Layout()
            return area
        }
        let last = tile.isHorizontal ? horizontal : vertical
        let sizes = tile.isHorizontal ? TileFraction.widths : TileFraction.heights
        // A new edge starts at half. The remainder (%) wraps back to step zero.
        var step = 0
        if let last, last.edge == tile { step = (last.step + 1) % sizes.count }

        // Preserve an existing tile, including the size an app actually
        // accepted. A floating window starts with a clean half-screen tile.
        let tracked = horizontal != nil || vertical != nil
        let base = tracked || Self.isTiled(window, in: area) ? window : area
        let strip = tile.frame(in: area, fraction: sizes[step])
        if tile.isHorizontal {
            horizontal = (tile, step)
            return CGRect(x: strip.minX, y: base.minY, width: strip.width, height: base.height)
        }
        vertical = (tile, step)
        return CGRect(x: base.minX, y: strip.minY, width: base.width, height: strip.height)
    }

    // Recognize a tile after switching windows or relaunching. Both axes
    // must line up with a screen edge and have a size Tiles would produce.
    private static func isTiled(_ window: CGRect, in area: CGRect) -> Bool {
        func fits(_ sizes: [TileFraction], offset: CGFloat, length: CGFloat, total: CGFloat) -> Bool {
            guard offset == 0 || offset + length == total else { return false }
            return sizes.contains { $0.length(of: total, fromEnd: offset != 0) == length }
        }
        return fits(TileFraction.widths, offset: window.minX - area.minX, length: window.width, total: area.width)
            && fits(TileFraction.heights, offset: window.minY - area.minY, length: window.height, total: area.height)
    }
}

// AppKit gives us two rectangles per display. Use the whole display to
// locate the window, then fit the tile inside the space left by the Dock
// and menu bar. Keeping just the rectangles makes this easy to test.
struct Display {
    let frame: CGRect
    let visibleFrame: CGRect

    static func usableArea(for window: CGRect, on displays: [Display]) -> CGRect? {
        // NSScreen.screens starts with the primary display. AppKit measures
        // y UP from its bottom. Accessibility measures y DOWN from its top.
        // Every display shares that one origin, even one above the primary.
        guard let primary = displays.first else { return nil }
        func flip(_ rect: CGRect) -> CGRect {
            CGRect(x: rect.minX, y: primary.frame.maxY - rect.maxY,
                   width: rect.width, height: rect.height)
        }

        // When a window straddles two displays, keep it on the one that
        // contains more of it. The mouse can be anywhere.
        var best = primary
        var largestOverlap: CGFloat = 0
        for display in displays {
            let overlap = window.intersection(flip(display.frame))
            let area = overlap.width * overlap.height
            if area > largestOverlap {
                best = display
                largestOverlap = area
            }
        }
        return flip(best.visibleFrame)
    }
}

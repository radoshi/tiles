import Foundation

// Only the left and right commands have more than one width.
// Reading down the switch gives the order of successive presses.
enum TileWidth {
    case half, third, full, twoThirds

    var next: TileWidth {
        switch self {
        case .half:      .third
        case .third:     .full
        case .full:      .twoThirds
        case .twoThirds: .half
        }
    }
}

// A Swift enum lists all the possible choices. The compiler checks that
// the switch below handles every one, even if you add another later.
enum Tile: String, CaseIterable, Codable {
    case left, right, top, bottom, fill

    // These rectangles use Accessibility coordinates. The origin is at
    // the top left, so moving down the display increases y.
    func frame(in area: CGRect, width: TileWidth = .half) -> CGRect {
        let rows = area.divided(atDistance: floor(area.height / 2), from: .minYEdge)
        switch self {
        case .top:    return rows.slice
        case .bottom: return rows.remainder
        case .fill:   return area
        case .left, .right:
            // Keep each split on a whole point. Give the larger pane any
            // leftover points so a third and the opposite two thirds meet.
            let third = floor(area.width / 3)
            let half = floor(area.width / 2)
            let length: CGFloat
            switch width {
            case .half:      length = self == .left ? half : area.width - half
            case .third:     length = third
            case .full:      length = area.width
            case .twoThirds: length = area.width - third
            }
            let edge: CGRectEdge = self == .left ? .minXEdge : .maxXEdge
            return area.divided(atDistance: length, from: edge).slice
        }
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

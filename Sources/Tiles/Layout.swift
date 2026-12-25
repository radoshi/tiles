import Foundation

// A Swift enum lists all the possible choices. The compiler checks that
// the switch below handles every one, even if you add another later.
enum Tile: String, CaseIterable, Codable {
    case left, right, top, bottom, fill

    // These rectangles use Accessibility coordinates. The origin is at
    // the top left, so moving down the display increases y.
    func frame(in area: CGRect) -> CGRect {
        // Split at a whole point. On a 1,441-point display the two halves
        // are 720 and 721 points wide, with no gap or overlap.
        let columns = area.divided(atDistance: floor(area.width / 2), from: .minXEdge)
        let rows = area.divided(atDistance: floor(area.height / 2), from: .minYEdge)

        switch self {
        case .left:   return columns.slice
        case .right:  return columns.remainder
        case .top:    return rows.slice
        case .bottom: return rows.remainder
        case .fill:   return area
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

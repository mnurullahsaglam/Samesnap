import CoreGraphics
import Testing
@testable import SamesnapCore

@Suite struct SnappingTests {
    let window = CGRect(x: 0, y: 39, width: 1710, height: 1017)

    @Test func movedBoxSnapsBackOntoWindow() {
        // The 22 pt slip from the field report is too far to snap; 6 pt snaps.
        #expect(Snapping.move(window.offsetBy(dx: 0, dy: -6), window: window) == window)
        #expect(Snapping.move(window.offsetBy(dx: 0, dy: -22), window: window) == window.offsetBy(dx: 0, dy: -22))
    }

    @Test func movedSmallBoxSnapsNearestEdge() {
        let box = CGRect(x: 5, y: 500, width: 100, height: 100)
        #expect(Snapping.move(box, window: window) == CGRect(x: 0, y: 500, width: 100, height: 100))
    }

    @Test func handlePointSnapsOnlyItsAxes() {
        let p = CGPoint(x: 1705, y: 45)
        #expect(Snapping.handlePoint(p, handle: .right, window: window) == CGPoint(x: 1710, y: 45))
        #expect(Snapping.handlePoint(p, handle: .top, window: window) == CGPoint(x: 1705, y: 39))
        #expect(Snapping.handlePoint(p, handle: .topRight, window: window) == CGPoint(x: 1710, y: 39))
        #expect(Snapping.handlePoint(CGPoint(x: 900, y: 600), handle: .topRight, window: window) == CGPoint(x: 900, y: 600))
    }

    @Test func drawnBoxSnapsEveryNearEdge() {
        let box = CGRect(x: 3, y: 44, width: 500, height: 300)
        #expect(Snapping.drawn(box, window: window) == CGRect(x: 0, y: 39, width: 503, height: 305))
    }

    @Test func boxBeyondWindowIsLeftAlone() {
        let box = CGRect(x: -60, y: 0, width: 1830, height: 1100)
        #expect(Snapping.drawn(box, window: window) == box)
    }
}

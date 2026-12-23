import CoreGraphics
import Foundation
import Testing
@testable import SamesnapCore

@Suite struct RegionMemoryTests {
    let app = "com.example.app"
    let window = CGRect(x: 100, y: 200, width: 120, height: 180)

    @Test func missStartsWithFullWindow() {
        #expect(RegionMemory().startingBox(bundleID: app, window: window) == window)
    }

    @Test func remembersBoxForSameSize() {
        var memory = RegionMemory()
        let box = CGRect(x: 110, y: 215, width: 80, height: 150)
        memory.record(box: box, bundleID: app, window: window)
        #expect(memory.startingBox(bundleID: app, window: window) == box)
    }

    @Test func boxFollowsMovedWindow() {
        var memory = RegionMemory()
        memory.record(box: CGRect(x: 110, y: 215, width: 80, height: 150), bundleID: app, window: window)
        let moved = window.offsetBy(dx: 500, dy: -50)
        #expect(memory.startingBox(bundleID: app, window: moved) == CGRect(x: 610, y: 165, width: 80, height: 150))
    }

    @Test func resizedWindowStartsFull_andOldSizeComesBack() {
        var memory = RegionMemory()
        let box = CGRect(x: 110, y: 215, width: 80, height: 150)
        memory.record(box: box, bundleID: app, window: window)
        let bigger = CGRect(x: 100, y: 200, width: 300, height: 180)
        #expect(memory.startingBox(bundleID: app, window: bigger) == bigger)
        #expect(memory.startingBox(bundleID: app, window: window) == box)
    }

    @Test func boxBeyondWindowIsKept() {
        var memory = RegionMemory()
        let box = CGRect(x: 50, y: 150, width: 400, height: 400)
        memory.record(box: box, bundleID: app, window: window)
        #expect(memory.startingBox(bundleID: app, window: window) == box)
    }

    @Test func otherAppIsSeparate() {
        var memory = RegionMemory()
        memory.record(box: CGRect(x: 110, y: 215, width: 80, height: 150), bundleID: app, window: window)
        #expect(memory.rememberedBox(bundleID: "com.other", window: window) == nil)
    }

    @Test func fullWindowCaptureForgetsEntry() {
        var memory = RegionMemory()
        memory.record(box: CGRect(x: 110, y: 215, width: 80, height: 150), bundleID: app, window: window)
        memory.record(box: window, bundleID: app, window: window)
        #expect(memory.count == 0)
    }

    @Test func subPointWindowSizesShareKey() {
        #expect(WindowKey(bundleID: app, windowSize: CGSize(width: 120.2, height: 179.8))
            == WindowKey(bundleID: app, windowSize: CGSize(width: 120, height: 180)))
    }

    @Test func roundTripsThroughJSON() throws {
        var memory = RegionMemory()
        memory.record(box: CGRect(x: 110, y: 215, width: 80, height: 150), bundleID: app, window: window)
        #expect(try RegionMemory(data: memory.encoded()) == memory)
    }
}

@Suite struct BoxEditingTests {
    let box = CGRect(x: 10, y: 10, width: 80, height: 150)

    @Test func moveAndResize() {
        #expect(BoxEditing.move(box, dx: 10, dy: -1) == CGRect(x: 20, y: 9, width: 80, height: 150))
        #expect(BoxEditing.resize(box, dw: -100, dh: 5) == CGRect(x: 10, y: 10, width: 1, height: 155))
    }

    @Test func dragHandleFlipsPastOppositeEdge() {
        let result = BoxEditing.drag(box, handle: .right, to: CGPoint(x: 0, y: 0))
        #expect(result == CGRect(x: 0, y: 10, width: 10, height: 150))
    }

    @Test func dragFromStartKeepsOppositeEdgeAcrossEvents() {
        let start = CGRect(x: 100, y: 0, width: 100, height: 50)
        #expect(BoxEditing.drag(start, handle: .right, to: CGPoint(x: 90, y: 0)) == CGRect(x: 90, y: 0, width: 10, height: 50))
        #expect(BoxEditing.drag(start, handle: .right, to: CGPoint(x: 80, y: 0)) == CGRect(x: 80, y: 0, width: 20, height: 50))
        #expect(BoxEditing.drag(start, handle: .right, to: CGPoint(x: 150, y: 0)) == CGRect(x: 100, y: 0, width: 50, height: 50))
    }

    @Test func labels() {
        #expect(BoxEditing.sizeLabel(box, scale: 1, pixelsFirst: false) == "80 × 150 pt")
        #expect(BoxEditing.sizeLabel(box, scale: 2, pixelsFirst: false) == "80 × 150 pt  (160 × 300 px)")
        #expect(BoxEditing.sizeLabel(box, scale: 2, pixelsFirst: true) == "160 × 300 px  (80 × 150 pt)")
    }
}

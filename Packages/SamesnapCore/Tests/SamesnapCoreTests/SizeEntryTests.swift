import CoreGraphics
import Testing
@testable import SamesnapCore

@Suite struct SizeEntryTests {
    let box = CGRect(x: 5, y: 6, width: 100, height: 200)

    @Test(arguments: ["80x150", "80 150", "80×150", "80,150", " 80 x 150 "])
    func parsesBoth(_ text: String) {
        #expect(SizeEntry.apply(text, to: box) == CGRect(x: 5, y: 6, width: 80, height: 150))
    }

    @Test func widthOnly() {
        #expect(SizeEntry.apply("80", to: box) == CGRect(x: 5, y: 6, width: 80, height: 200))
    }

    @Test(arguments: ["", "x", "0x10", "a", "1x2x3", "-5x10"])
    func rejects(_ text: String) {
        #expect(SizeEntry.apply(text, to: box) == nil)
    }
}

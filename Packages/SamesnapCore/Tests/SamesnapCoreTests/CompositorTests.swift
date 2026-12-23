import CoreGraphics
import Testing
@testable import SamesnapCore

@Suite struct CompositorTests {
    /// Image whose top half is red and bottom half is blue (top as seen on screen).
    func twoTone(width: Int, height: Int) -> CGImage {
        let ctx = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                            space: CGColorSpace(name: CGColorSpace.sRGB)!,
                            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        ctx.setFillColor(red: 0, green: 0, blue: 1, alpha: 1)
        ctx.fill(CGRect(x: 0, y: 0, width: width, height: height / 2)) // y-up: bottom half
        ctx.setFillColor(red: 1, green: 0, blue: 0, alpha: 1)
        ctx.fill(CGRect(x: 0, y: height / 2, width: width, height: height / 2))
        return ctx.makeImage()!
    }

    func solid(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, width: Int, height: Int) -> CGImage {
        let ctx = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                            space: CGColorSpace(name: CGColorSpace.sRGB)!,
                            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        ctx.setFillColor(red: r, green: g, blue: b, alpha: 1)
        ctx.fill(CGRect(x: 0, y: 0, width: width, height: height))
        return ctx.makeImage()!
    }

    /// RGBA at (x, y) with y measured from the top.
    func pixel(_ image: CGImage, _ x: Int, _ y: Int) -> [UInt8] {
        var data = [UInt8](repeating: 0, count: 4)
        let ctx = CGContext(data: &data, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
                            space: CGColorSpace(name: CGColorSpace.sRGB)!,
                            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        ctx.draw(image, in: CGRect(x: -x, y: -(image.height - 1 - y), width: image.width, height: image.height))
        return data
    }

    @Test func cropsTopHalfAtRetinaScale() throws {
        let still = Compositor.Still(image: twoTone(width: 200, height: 200), frame: CGRect(x: 0, y: 0, width: 100, height: 100))
        let image = try #require(Compositor.crop(CGRect(x: 10, y: 10, width: 20, height: 30), from: [still], scale: 2))
        #expect(image.width == 40 && image.height == 60)
        #expect(pixel(image, 20, 30)[0] > 200) // red: box is in the top half
    }

    @Test func cropsBottomHalf() throws {
        let still = Compositor.Still(image: twoTone(width: 100, height: 100), frame: CGRect(x: 0, y: 0, width: 100, height: 100))
        let image = try #require(Compositor.crop(CGRect(x: 0, y: 60, width: 10, height: 10), from: [still], scale: 1))
        #expect(pixel(image, 5, 5)[2] > 200) // blue
    }

    @Test func stitchesTwoDisplaysAndLeavesGapsTransparent() throws {
        let left = Compositor.Still(image: solid(1, 0, 0, width: 100, height: 100), frame: CGRect(x: 0, y: 0, width: 100, height: 100))
        let right = Compositor.Still(image: solid(0, 1, 0, width: 100, height: 50), frame: CGRect(x: 100, y: 0, width: 100, height: 50))
        let image = try #require(Compositor.crop(CGRect(x: 90, y: 40, width: 20, height: 20), from: [left, right], scale: 1))
        #expect(pixel(image, 2, 2)[0] > 200)   // left display: red
        #expect(pixel(image, 15, 2)[1] > 200)  // right display: green
        #expect(pixel(image, 15, 15)[3] == 0)  // below right display: transparent
    }

    @Test func geometryRoundTrips() {
        let appKit = CGRect(x: 10, y: 700, width: 100, height: 50)
        let global = ScreenGeometry.globalRect(fromAppKit: appKit, primaryHeight: 900)
        #expect(global == CGRect(x: 10, y: 150, width: 100, height: 50))
        #expect(ScreenGeometry.appKitRect(fromGlobal: global, primaryHeight: 900) == appKit)
    }

    @Test func outputScalePicksHighestTouched() {
        let displays: [(frame: CGRect, scale: CGFloat)] = [
            (CGRect(x: 0, y: 0, width: 100, height: 100), 2),
            (CGRect(x: 100, y: 0, width: 100, height: 100), 1),
        ]
        #expect(ScreenGeometry.outputScale(for: CGRect(x: 120, y: 0, width: 10, height: 10), displays: displays) == 1)
        #expect(ScreenGeometry.outputScale(for: CGRect(x: 90, y: 0, width: 20, height: 10), displays: displays) == 2)
    }
}

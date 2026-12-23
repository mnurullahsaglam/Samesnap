import CoreGraphics

/// Crops a box out of one or more frozen display stills. Parts of the box that fall
/// outside every display stay transparent.
public enum Compositor {
    public struct Still {
        public let image: CGImage
        /// Display frame in global coordinates (points, top-left origin).
        public let frame: CGRect

        public init(image: CGImage, frame: CGRect) {
            self.image = image
            self.frame = frame
        }
    }

    public static func crop(_ box: CGRect, from stills: [Still], scale: CGFloat) -> CGImage? {
        let box = box.standardized
        let width = Int((box.width * scale).rounded())
        let height = Int((box.height * scale).rounded())
        guard width > 0, height > 0,
              let context = CGContext(
                  data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                  space: CGColorSpace(name: CGColorSpace.sRGB)!,
                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
              )
        else { return nil }

        context.interpolationQuality = .high
        // Flip so drawing uses top-left origin like global coordinates.
        context.translateBy(x: 0, y: CGFloat(height))
        context.scaleBy(x: 1, y: -1)

        for still in stills where still.frame.intersects(box) {
            let dest = CGRect(
                x: (still.frame.minX - box.minX) * scale,
                y: (still.frame.minY - box.minY) * scale,
                width: still.frame.width * scale,
                height: still.frame.height * scale
            )
            // CGContext.draw expects y-up; undo the flip locally for the image.
            context.saveGState()
            context.translateBy(x: 0, y: dest.maxY)
            context.scaleBy(x: 1, y: -1)
            context.draw(still.image, in: CGRect(x: dest.minX, y: 0, width: dest.width, height: dest.height))
            context.restoreGState()
        }
        return context.makeImage()
    }
}

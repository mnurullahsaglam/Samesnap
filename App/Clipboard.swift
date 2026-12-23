import AppKit

enum Clipboard {
    /// Copy as PNG and TIFF, sized in points so it pastes at screen size.
    static func copy(_ image: CGImage, scale: CGFloat) {
        let rep = NSBitmapImageRep(cgImage: image)
        rep.size = NSSize(width: CGFloat(image.width) / scale, height: CGFloat(image.height) / scale)
        let board = NSPasteboard.general
        board.clearContents()
        board.declareTypes([.png, .tiff], owner: nil)
        if let png = rep.representation(using: .png, properties: [:]) { board.setData(png, forType: .png) }
        if let tiff = rep.tiffRepresentation { board.setData(tiff, forType: .tiff) }
    }

    static func pngData(_ image: CGImage, scale: CGFloat) -> Data? {
        let rep = NSBitmapImageRep(cgImage: image)
        rep.size = NSSize(width: CGFloat(image.width) / scale, height: CGFloat(image.height) / scale)
        return rep.representation(using: .png, properties: [:])
    }
}

enum ShutterSound {
    private static let sound: NSSound? = {
        let path = "/System/Library/Components/CoreAudio.component/Contents/SharedSupport/SystemSounds/system/Screen Capture.aif"
        return NSSound(contentsOfFile: path, byReference: true)
    }()

    @MainActor static func play() { sound?.stop(); sound?.play() }
}

enum FileSaver {
    /// Writes "Samesnap 2026-12-23 at 03.40.12.png" into the chosen folder.
    @MainActor
    static func save(_ image: CGImage, scale: CGFloat) {
        guard let folder = Preferences.shared.resolvedFolder(),
              let data = Clipboard.pngData(image, scale: scale) else { return }
        guard folder.startAccessingSecurityScopedResource() else { return }
        defer { folder.stopAccessingSecurityScopedResource() }
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd 'at' HH.mm.ss"
        var url = folder.appendingPathComponent("Samesnap \(formatter.string(from: .now)).png")
        var n = 2
        while FileManager.default.fileExists(atPath: url.path) {
            url = folder.appendingPathComponent("Samesnap \(formatter.string(from: .now)) \(n).png"); n += 1
        }
        try? data.write(to: url)
    }
}

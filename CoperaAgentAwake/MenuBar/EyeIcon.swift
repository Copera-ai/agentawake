import AppKit

/// Menu bar glyphs: an open eye while the Mac stays awake, a closed one while it sleeps
/// normally. Template images, so macOS tints them for any menu bar.
enum EyeIcon {
    static func image(awake: Bool) -> NSImage {
        let image = NSImage(size: NSSize(width: 20, height: 16), flipped: false) { _ in
            NSColor.black.set()
            if awake { drawOpen() } else { drawClosed() }
            return true
        }
        image.isTemplate = true
        return image
    }

    private static func drawOpen() {
        let lids = NSBezierPath()
        lids.move(to: NSPoint(x: 1.5, y: 8))
        lids.curve(to: NSPoint(x: 18.5, y: 8), controlPoint1: NSPoint(x: 5.5, y: 15), controlPoint2: NSPoint(x: 14.5, y: 15))
        lids.curve(to: NSPoint(x: 1.5, y: 8), controlPoint1: NSPoint(x: 14.5, y: 1), controlPoint2: NSPoint(x: 5.5, y: 1))
        lids.close()
        stroke(lids)
        NSBezierPath(ovalIn: NSRect(x: 7.3, y: 5.3, width: 5.4, height: 5.4)).fill()
    }

    private static func drawClosed() {
        let lid = NSBezierPath()
        lid.move(to: NSPoint(x: 2, y: 9.5))
        lid.curve(to: NSPoint(x: 18, y: 9.5), controlPoint1: NSPoint(x: 6, y: 4.5), controlPoint2: NSPoint(x: 14, y: 4.5))
        let lashes: [(NSPoint, NSPoint)] = [
            (NSPoint(x: 4.6, y: 7.3), NSPoint(x: 3.2, y: 5.1)),
            (NSPoint(x: 8.2, y: 5.9), NSPoint(x: 7.6, y: 3.3)),
            (NSPoint(x: 11.8, y: 5.9), NSPoint(x: 12.4, y: 3.3)),
            (NSPoint(x: 15.4, y: 7.3), NSPoint(x: 16.8, y: 5.1)),
        ]
        for (start, end) in lashes {
            lid.move(to: start)
            lid.line(to: end)
        }
        stroke(lid)
    }

    private static func stroke(_ path: NSBezierPath) {
        path.lineWidth = 1.5
        path.lineCapStyle = .round
        path.lineJoinStyle = .round
        path.stroke()
    }
}

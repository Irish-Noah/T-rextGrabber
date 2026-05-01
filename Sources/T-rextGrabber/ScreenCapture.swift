import Cocoa

struct ScreenCapture {
    /// Capture the given rect from the screen, excluding overlay windows
    static func capture(rect: CGRect, screen: NSScreen) -> CGImage? {
        // CGWindowListCreateImage uses Quartz coordinates (origin top-left)
        // The rect from CaptureResult is already in Quartz screen coordinates
        let image = CGWindowListCreateImage(
            rect,
            .optionOnScreenBelowWindow,
            kCGNullWindowID,
            [.bestResolution, .nominalResolution]
        )
        return image
    }
}

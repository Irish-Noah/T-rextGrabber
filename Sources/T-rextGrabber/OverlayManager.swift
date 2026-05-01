import Cocoa

struct CaptureResult {
    let rect: CGRect       // Quartz screen coordinates (origin top-left)
    let screen: NSScreen
}

class OverlayManager {
    static let shared = OverlayManager()

    private var overlayWindows: [OverlayWindow] = []
    private var completion: ((CaptureResult) -> Void)?
    private var activeScreen: NSScreen?

    private init() {}

    func startCapture(completion: @escaping (CaptureResult) -> Void) {
        self.completion = completion
        dismiss()

        NSApp.activate(ignoringOtherApps: true)

        for screen in NSScreen.screens {
            let window = OverlayWindow(screen: screen)
            let overlayView = OverlayView(frame: screen.frame)

            overlayView.onSelection = { [weak self] rect in
                guard let self = self else { return }
                let result = CaptureResult(rect: rect, screen: screen)
                self.dismiss()
                self.completion?(result)
            }

            overlayView.onCancel = { [weak self] in
                self?.dismiss()
            }

            window.contentView = overlayView
            window.makeKeyAndOrderFront(nil)
            overlayWindows.append(window)
        }

        // Make the first overlay window key for keyboard events
        overlayWindows.first?.makeKey()
    }

    func dismiss() {
        for window in overlayWindows {
            window.close()
        }
        overlayWindows.removeAll()
        activeScreen = nil
    }
}

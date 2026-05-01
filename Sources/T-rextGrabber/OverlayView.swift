import Cocoa

class OverlayView: NSView {
    private var selectionRect: NSRect = .zero
    private var dragOrigin: NSPoint = .zero
    private var isDragging = false

    var onSelection: ((CGRect) -> Void)?
    var onCancel: (() -> Void)?

    private let minimumSelectionSize: CGFloat = 10

    override var isFlipped: Bool { true }

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)

        // Draw 20% dark overlay
        NSColor.black.withAlphaComponent(0.2).setFill()
        bounds.fill()

        if isDragging && selectionRect.width > 0 && selectionRect.height > 0 {
            // Punch a clear hole for the selection area
            NSColor.clear.setFill()
            selectionRect.fill(using: .copy)

            // Draw selection border
            NSColor.white.withAlphaComponent(0.8).setStroke()
            let path = NSBezierPath(rect: selectionRect)
            path.lineWidth = 1.5
            path.stroke()
        }
    }

    override func resetCursorRects() {
        addCursorRect(bounds, cursor: .crosshair)
    }

    override var acceptsFirstResponder: Bool { true }

    override func mouseDown(with event: NSEvent) {
        dragOrigin = convert(event.locationInWindow, from: nil)
        selectionRect = .zero
        isDragging = true
    }

    override func mouseDragged(with event: NSEvent) {
        let currentPoint = convert(event.locationInWindow, from: nil)

        selectionRect = NSRect(
            x: min(dragOrigin.x, currentPoint.x),
            y: min(dragOrigin.y, currentPoint.y),
            width: abs(currentPoint.x - dragOrigin.x),
            height: abs(currentPoint.y - dragOrigin.y)
        )

        needsDisplay = true
    }

    override func mouseUp(with event: NSEvent) {
        isDragging = false

        guard selectionRect.width >= minimumSelectionSize &&
              selectionRect.height >= minimumSelectionSize else {
            selectionRect = .zero
            needsDisplay = true
            return
        }

        // Convert view-local rect to global screen coordinates
        guard let window = self.window, let screen = window.screen else { return }

        let windowRect = convert(selectionRect, to: nil)
        let screenRect = window.convertToScreen(windowRect)

        // Convert from AppKit coordinates (origin bottom-left) to Quartz coordinates (origin top-left)
        let mainScreenHeight = NSScreen.screens.first?.frame.height ?? screen.frame.height
        let quartzRect = CGRect(
            x: screenRect.origin.x,
            y: mainScreenHeight - screenRect.origin.y - screenRect.height,
            width: screenRect.width,
            height: screenRect.height
        )

        onSelection?(quartzRect)
    }

    override func keyDown(with event: NSEvent) {
        if event.keyCode == 53 { // Escape
            onCancel?()
        }
    }
}

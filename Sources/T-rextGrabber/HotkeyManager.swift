import Cocoa

class HotkeyManager {
    static let shared = HotkeyManager()

    private var eventTap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?
    private var retryTimer: Timer?
    var onHotkey: (() -> Void)?

    private init() {}

    /// Check if Accessibility permission is granted, optionally triggering the system prompt
    static func checkAccessibility(prompt: Bool = false) -> Bool {
        let options: NSDictionary = [kAXTrustedCheckOptionPrompt.takeUnretainedValue(): prompt]
        return AXIsProcessTrustedWithOptions(options)
    }

    func register() {
        guard eventTap == nil else { return }

        // Use the system's native prompt — this correctly identifies our binary
        let trusted = HotkeyManager.checkAccessibility(prompt: true)
        if !trusted {
            print("Accessibility permission not granted. Will retry in 5s...")
            scheduleRetry()
            return
        }

        let eventMask: CGEventMask = (1 << CGEventType.keyDown.rawValue)

        guard let tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .listenOnly,
            eventsOfInterest: eventMask,
            callback: hotkeyCallback,
            userInfo: Unmanaged.passUnretained(self).toOpaque()
        ) else {
            print("Failed to create event tap (unexpected). Retrying in 5s...")
            scheduleRetry()
            return
        }

        retryTimer?.invalidate()
        retryTimer = nil

        eventTap = tap
        runLoopSource = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
        CFRunLoopAddSource(CFRunLoopGetCurrent(), runLoopSource, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
        print("Global hotkey registered (Cmd+Shift+T)")
    }

    private func scheduleRetry() {
        retryTimer?.invalidate()
        retryTimer = Timer.scheduledTimer(withTimeInterval: 5.0, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            // Check without prompting on retry — avoid spamming
            if HotkeyManager.checkAccessibility(prompt: false) {
                self.retryTimer?.invalidate()
                self.retryTimer = nil
                self.register()
            } else {
                print("Still waiting for Accessibility permission...")
            }
        }
    }

    func unregister() {
        retryTimer?.invalidate()
        retryTimer = nil
        if let tap = eventTap {
            CGEvent.tapEnable(tap: tap, enable: false)
        }
        if let source = runLoopSource {
            CFRunLoopRemoveSource(CFRunLoopGetCurrent(), source, .commonModes)
        }
        eventTap = nil
        runLoopSource = nil
    }
}

private func hotkeyCallback(
    proxy: CGEventTapProxy,
    type: CGEventType,
    event: CGEvent,
    userInfo: UnsafeMutableRawPointer?
) -> Unmanaged<CGEvent>? {
    guard type == .keyDown else {
        return Unmanaged.passRetained(event)
    }

    let keyCode = event.getIntegerValueField(.keyboardEventKeycode)
    let flags = event.flags

    // Cmd+Shift+T: keyCode 17 = 'T'
    let hasCmd = flags.contains(.maskCommand)
    let hasShift = flags.contains(.maskShift)

    if keyCode == 17 && hasCmd && hasShift {
        if let userInfo = userInfo {
            let manager = Unmanaged<HotkeyManager>.fromOpaque(userInfo).takeUnretainedValue()
            DispatchQueue.main.async {
                manager.onHotkey?()
            }
        }
    }

    // listenOnly tap — always pass event through
    return Unmanaged.passRetained(event)
}

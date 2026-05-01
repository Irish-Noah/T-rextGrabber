import Cocoa

class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem!

    func applicationDidFinishLaunching(_ notification: Notification) {
        setupMenuBar()
        setupHotkey()
    }

    private func setupHotkey() {
        HotkeyManager.shared.onHotkey = { [weak self] in
            self?.captureText()
        }
        HotkeyManager.shared.register()
    }

    private func setupMenuBar() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)

        if let button = statusItem.button {
            if let icon = NSImage(named: "MenuBarIcon") {
                icon.isTemplate = true
                button.image = icon
            }
        }

        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: "Capture Text (⌘⇧T)", action: #selector(captureText), keyEquivalent: ""))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "Quit", action: #selector(quitApp), keyEquivalent: "q"))
        statusItem.menu = menu
    }

    @objc private func captureText() {
        OverlayManager.shared.startCapture { result in
            guard let image = ScreenCapture.capture(rect: result.rect, screen: result.screen) else {
                print("Screen capture failed")
                OutputHandler.handleResult(text: nil)
                return
            }

            OCREngine.recognizeText(in: image) { text in
                DispatchQueue.main.async {
                    OutputHandler.handleResult(text: text)
                }
            }
        }
    }

    @objc private func quitApp() {
        NSApplication.shared.terminate(nil)
    }
}

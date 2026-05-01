import Cocoa
import UserNotifications

struct OutputHandler {
    /// Copy text to clipboard and show notification
    static func handleResult(text: String?) {
        if let text = text {
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(text, forType: .string)
            showNotification(title: "T-rextGrabber", body: "Text copied to clipboard")
        } else {
            showNotification(title: "T-rextGrabber", body: "No text found")
        }
    }

    private static func showNotification(title: String, body: String) {
        let center = UNUserNotificationCenter.current()
        center.requestAuthorization(options: [.alert, .sound]) { _, _ in }

        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default

        let request = UNNotificationRequest(
            identifier: UUID().uuidString,
            content: content,
            trigger: nil
        )
        center.add(request)
    }
}

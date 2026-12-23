import AppKit
import UserNotifications

/// Etodo arka plandayken biten indirmeyi ve hazır güncellemeyi Mac bildirimiyle haber verir.
@MainActor
enum DoneNotifier {
    /// İzin penceresi ilk indirmede bir kez çıkar; reddedilirse sessizce geçilir.
    static func requestPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }

    static func notify(_ files: [URL]) {
        guard !NSApp.isActive, let first = files.first else { return }
        post(title: "İndirme bitti",
             body: files.count == 1 ? first.deletingPathExtension().lastPathComponent : "\(files.count) dosya indirildi")
    }

    static func post(title: String, body: String) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil))
    }
}

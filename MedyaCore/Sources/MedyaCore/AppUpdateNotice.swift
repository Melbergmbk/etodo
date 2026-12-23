/// Uygulamanın kendi güncellemesiyle ilgili haberler.
public enum AppUpdateNotice {
    public static let readyToast = "Yeni sürüm hazır; \(AppIdentity.displayName) kapanınca kurulacak"

    public static func readyBody(version: String) -> String {
        "\(AppIdentity.displayName) \(version), uygulama kapanınca kurulacak."
    }

    /// Güncellemeden sonraki ilk açılışın haberi; ilk kurulumda ve aynı sürümde `nil`.
    public static func afterLaunch(previous: String?, current: String) -> String? {
        guard let previous, previous != current else { return nil }
        return "\(AppIdentity.displayName) \(current) sürümüne güncellendi"
    }

    /// Disk görüntüsünden ya da macOS'un salt okunur geçici kopyasından çalışan uygulamanın üzerine yazılamaz.
    public static func cannotUpdate(bundlePath: String) -> Bool {
        bundlePath.hasPrefix("/Volumes/") || bundlePath.contains("/AppTranslocation/")
    }
}

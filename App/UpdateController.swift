import AppKit
import Sparkle
import MedyaCore

/// Sparkle'ı sarar: yeni sürüm arka planda iner, uygulama kapanınca kurulur; rozet ve haberler buradan beslenir.
@MainActor @Observable
final class UpdateController: NSObject, SPUUpdaterDelegate {
    private static let lastCheckKey = "lastSuccessfulUpdateCheck"
    private static let lastVersionKey = "lastRunVersion"

    private(set) var appUpdateAvailable = false
    private(set) var lastSuccessfulCheck: Date? = UserDefaults.standard.object(forKey: lastCheckKey) as? Date
    @ObservationIgnored private var controller: SPUStandardUpdaterController?
    @ObservationIgnored private var ready: (version: String, install: () -> Void)?
    @ObservationIgnored weak var model: AppModel?

    override init() {
        super.init()
        controller = SPUStandardUpdaterController(startingUpdater: true, updaterDelegate: self, userDriverDelegate: nil)
    }

    func badge(at now: Date) -> UpdateBadgeState {
        UpdateSchedule.badge(appUpdateAvailable: appUpdateAvailable, lastSuccessfulCheck: lastSuccessfulCheck, now: now)
    }

    /// İndirilip hazırlanmış sürüm varsa hemen kurmayı önerir, yoksa Sparkle'ın kendi kontrolünü açar.
    func checkForUpdates() {
        if AppUpdateNotice.cannotUpdate(bundlePath: Bundle.main.bundlePath) { return warnWrongPlace() }
        guard let ready else { controller?.checkForUpdates(nil); return }
        let alert = NSAlert()
        alert.messageText = "\(AppIdentity.displayName) \(ready.version) hazır"
        guard model?.isBusy != true else {
            alert.informativeText = "İndirme sürüyor. Yeni sürüm, uygulamayı kapatınca kurulacak."
            alert.addButton(withTitle: "Tamam")
            alert.runModal()
            return
        }
        alert.informativeText = "Şimdi güncellersen uygulama kapanıp yeniden açılır. Yoksa uygulamayı kapatınca kendiliğinden kurulur."
        alert.addButton(withTitle: "Şimdi güncelle")
        alert.addButton(withTitle: "Sonra")
        if alert.runModal() == .alertFirstButtonReturn { ready.install() }
    }

    /// Açılışta bir kez: "güncellendi" haberi ve güncellenemeyecek yerden açılma uyarısı.
    func start(model: AppModel) {
        guard self.model == nil else { return }
        self.model = model
        if AppUpdateNotice.cannotUpdate(bundlePath: Bundle.main.bundlePath) { return warnWrongPlace() }
        let current = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
        let notice = AppUpdateNotice.afterLaunch(previous: UserDefaults.standard.string(forKey: Self.lastVersionKey), current: current)
        UserDefaults.standard.set(current, forKey: Self.lastVersionKey)
        if let notice { model.showToast(notice) }
    }

    private func warnWrongPlace() {
        let alert = NSAlert()
        alert.messageText = "\(AppIdentity.displayName) Uygulamalar klasöründe değil"
        alert.informativeText = "Buradan açılınca yeni sürümler kurulamaz. Uygulamayı kapat, \(AppIdentity.displayName) simgesini Finder'da Uygulamalar klasörüne sürükle ve oradan aç."
        alert.addButton(withTitle: "Tamam")
        alert.runModal()
    }

    private func becameReady(version: String, install: @escaping () -> Void) {
        ready = (version, install)
        appUpdateAvailable = true
        if NSApp.isActive {
            model?.showToast(AppUpdateNotice.readyToast)
        } else {
            DoneNotifier.post(title: "Yeni sürüm hazır", body: AppUpdateNotice.readyBody(version: version))
        }
    }

    /// `true`: kurulum anını biz seçeriz (rozet); her durumda uygulama kapanınca kurulur.
    nonisolated func updater(_ updater: SPUUpdater, willInstallUpdateOnQuit item: SUAppcastItem,
                             immediateInstallationBlock immediateInstallHandler: @escaping () -> Void) -> Bool {
        let version = item.displayVersionString
        nonisolated(unsafe) let install = immediateInstallHandler
        // Sparkle temsilcisini hep ana iş parçacığında çağırır.
        MainActor.assumeIsolated { becameReady(version: version, install: install) }
        return true
    }

    nonisolated func updater(_ updater: SPUUpdater, didFindValidUpdate item: SUAppcastItem) {
        Task { @MainActor in self.appUpdateAvailable = true }
    }

    nonisolated func updaterDidNotFindUpdate(_ updater: SPUUpdater, error: any Error) {
        Task { @MainActor in self.appUpdateAvailable = false }
    }

    /// Ağ/appcast hatası (örn. 404) başarılı kontrol sayılmaz; "güncelleme yok" sayılır.
    nonisolated func updater(_ updater: SPUUpdater, didFinishUpdateCycleFor updateCheck: SPUUpdateCheck, error: (any Error)?) {
        let ns = error as NSError?
        let completed = ns == nil || (ns?.domain == SUSparkleErrorDomain && ns?.code == Int(SUError.noUpdateError.rawValue))
        guard completed else { return }
        Task { @MainActor in
            let now = Date()
            self.lastSuccessfulCheck = now
            UserDefaults.standard.set(now, forKey: Self.lastCheckKey)
        }
    }
}

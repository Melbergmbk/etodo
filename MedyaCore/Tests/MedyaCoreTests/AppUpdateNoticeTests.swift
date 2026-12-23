import Testing
@testable import MedyaCore

@Suite struct AppUpdateNoticeTests {
    @Test func tellsOnceAfterUpdate() {
        #expect(AppUpdateNotice.afterLaunch(previous: nil, current: "0.1.3") == nil)
        #expect(AppUpdateNotice.afterLaunch(previous: "0.1.3", current: "0.1.3") == nil)
        #expect(AppUpdateNotice.afterLaunch(previous: "0.1.2", current: "0.1.3") == "Etodo 0.1.3 sürümüne güncellendi")
    }

    @Test func readyTextsNameTheVersion() {
        #expect(AppUpdateNotice.readyToast == "Yeni sürüm hazır; Etodo kapanınca kurulacak")
        #expect(AppUpdateNotice.readyBody(version: "0.1.3") == "Etodo 0.1.3, uygulama kapanınca kurulacak.")
    }

    /// macOS, Uygulamalar'a taşınmadan açılan uygulamayı salt okunur bir yerden çalıştırır; güncelleme yazılamaz.
    @Test func diskImageAndTranslocatedCopiesCannotUpdate() {
        #expect(AppUpdateNotice.cannotUpdate(bundlePath: "/Volumes/Etodo/Etodo.app"))
        #expect(AppUpdateNotice.cannotUpdate(bundlePath: "/private/var/folders/x/T/AppTranslocation/ABC/d/Etodo.app"))
        #expect(!AppUpdateNotice.cannotUpdate(bundlePath: "/Applications/Etodo.app"))
        #expect(!AppUpdateNotice.cannotUpdate(bundlePath: "/Users/a/Applications/Etodo.app"))
    }
}

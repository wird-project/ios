import SwiftUI
import WirdStore
import WirdUI

/// What the app does as it comes forward and is left, and as the place or a setting changes.
struct AppLife: ViewModifier {
    @Environment(Corpus.self) private var corpus
    @Environment(UserDatabase.self) private var database
    @Environment(PlaceAndTimes.self) private var times
    @Environment(Reminders.self) private var reminders
    @Environment(ProgramPictures.self) private var pictures
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage(SettingKey.firstOpen) private var firstOpen = FirstOpenStep.welcome

    let settings: UserDefaults

    func body(content: Content) -> some View {
        content
            .onChange(of: scenePhase, initial: true) { _, phase in
                switch phase {
                case .active:
                    times.location.foregroundBegan()
                    reminders.rebuild()
                case .background:
                    reminders.arriving = nil
                    database.save()
                default:
                    break
                }
            }
            .task(id: scenePhase) {
                switch scenePhase {
                case .active:
                    await reminders.permission.refresh()
                case .background:
                    await BackgroundRefresh.submit()
                default:
                    break
                }
            }
            .task(id: scenePhase == .active && firstOpen.allowsDownload) {
                if scenePhase == .active, firstOpen.allowsDownload {
                    await corpus.fetchQuran()
                }
            }
            .task(id: corpus.wait == .offline) { await corpus.fetchQuranOnceOnline() }
            .task { await reminders.follow() }
            .task { await pictures.follow() }
            .onReceive(NotificationCenter.default.publisher(
                for: UserDefaults.didChangeNotification, object: settings
            )) { _ in
                HeldOpen.share(settings)
            }
            .onAppear { HeldOpen.share(settings) }
    }
}

import SwiftUI
import WirdDomain
import WirdStore
import WirdUI

struct RootView: View {
    @Environment(UserDatabase.self) private var database
    @Environment(Corpus.self) private var corpus
    @Environment(SearchIndex.self) private var search
    @Environment(LibraryStore.self) private var library
    @Environment(Reminders.self) private var reminders
    @State private var tab = Place.today
    /// The touched reminder that Today comes forward for.
    @State private var arrival: ReminderArrival?
    @AppStorage(SettingKey.firstOpen) private var firstOpen = FirstOpenStep.welcome

    private enum Place {
        case today, library, quran, search
    }

    var body: some View {
        if database.trouble == .unread {
            UnreadView { database.readAgain() }
        } else if firstOpen != .done {
            FirstOpenView(step: Binding { firstOpen } set: {
                if $0 != .done {
                    Self.holdTouches()
                }
                firstOpen = $0
            })
        } else if corpus.hasQuran || QuranWait.isPassedOver {
            tabs
        } else {
            QuranWaitView()
        }
    }

    private static var appWindow: UIWindow? {
        UIApplication.shared.connectedScenes.compactMap { ($0 as? UIWindowScene)?.keyWindow }.first
    }

    /// A tap repeated as the first open moves on would land on the next screen's bars, which SwiftUI cannot hold.
    private static func holdTouches() {
        let window = appWindow
        window?.isUserInteractionEnabled = false
        Task {
            try? await Task.sleep(for: .milliseconds(500))
            window?.isUserInteractionEnabled = true
        }
    }

    private var tabs: some View {
        TabView(selection: $tab) {
            Tab("Today", systemImage: "sun.max.fill", value: .today) {
                MyWirdView(arrival: arrival)
            }
            Tab("Library", systemImage: "square.stack.fill", value: .library) {
                LibraryView()
            }
            Tab("Qur’an", image: "QuranTab", value: .quran) {
                QuranView()
            }
            Tab(value: .search, role: .search) {
                SearchView()
            }
        }
        .tabViewSearchActivation(.searchTabSelection)
        .environment(\.showToday, ShowTodayAction { tab = .today })
        .task(id: corpus.quranRevision) { await search.prepare() }
        .onChange(of: corpus.quranRevision) { library.nameAgain() }
        .task(id: reminders.arriving) {
            guard let arriving = reminders.arriving else { return arrival = nil }
            if await Self.appWindow?.closeAll(withPages: tab == .today) != false {
                (tab, arrival) = (.today, arriving)
            }
        }
    }
}

#if DEBUG
    #Preview("The app") {
        let models = AppModels.withMyWird()
        models.settings.set(FirstOpenStep.done.rawValue, forKey: SettingKey.firstOpen)
        return RootView().models(models)
    }

    #Preview("The first open") {
        RootView().models(.bundledPreview(language: .english))
    }

    #Preview("No Qurʾān yet") {
        let models = AppModels.bundledPreview(language: .english, waiting: .loading(0.4))
        models.settings.set(FirstOpenStep.done.rawValue, forKey: SettingKey.firstOpen)
        return RootView().models(models)
    }
#endif

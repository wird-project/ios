import SwiftUI
import UserNotifications
import WirdDomain
import WirdStore
import WirdUI

#if DEBUG || TESTFLIGHT
    extension View {
        func debugSheet() -> some View {
            modifier(DebugSheetOnShake())
        }
    }

    /// Shaking opens the debug sheet. The App Store's build has none of this file.
    private struct DebugSheetOnShake: ViewModifier {
        @State private var isPresented = false

        func body(content: Content) -> some View {
            content
                .onReceive(NotificationCenter.default.publisher(for: .didShake)) { _ in isPresented = true }
                .sheet(isPresented: $isPresented) { DebugSheet() }
        }
    }

    private struct DebugSheet: View {
        @Environment(UserDatabase.self) private var database
        @Environment(MyWirdStore.self) private var myWird
        @Environment(NoteStore.self) private var notes
        @Environment(Corpus.self) private var corpus
        @Environment(Openings.self) private var openings
        @AppStorage(SettingKey.firstOpen) private var firstOpen = FirstOpenStep.welcome
        @AppStorage(SettingKey.firstOpenChoices) private var firstOpenChoices: Data?
        @State private var isConfirming = false
        @State private var isChoosing = false
        @State private var isShowingPictures = false
        @State private var failure: String?
        @State private var quranSteps = storedQuranSteps

        private static var storedQuranSteps: [String] {
            UserDefaults.standard.stringArray(forKey: SettingKey.quranDownloadSteps) ?? []
        }

        var body: some View {
            NavigationStack {
                Form {
                    Section {
                        Button { isChoosing = true } label: { Text(verbatim: "Read a Program") }
                        Button { isShowingPictures = true } label: { Text(verbatim: "See the pictures") }
                        Button { (firstOpen, firstOpenChoices) = (.welcome, nil) } label: {
                            Text(verbatim: "Show the first open again")
                        }
                        Menu {
                            ForEach(myWird.programs) { entry in
                                Button { Task { await remind(of: entry) } } label: {
                                    Text(verbatim: name(of: entry.program))
                                }
                            }
                        } label: {
                            Text(verbatim: "Send a reminder")
                        }
                    } footer: {
                        Text(verbatim: "A reminder of the Program comes in 5 seconds: lock the phone or leave the app.")
                    }
                    Section {
                        Button {
                            Task {
                                await corpus.fetchQuran(evenIfRecent: true)
                                quranSteps = Self.storedQuranSteps
                            }
                        } label: {
                            Text(verbatim: "Check the Qurʾān now")
                        }
                    } footer: {
                        Text(verbatim: quranSteps.isEmpty ? "No Qurʾān check yet." : quranSteps.joined(separator: "\n"))
                            .textSelection(.enabled)
                    }
                    Section {
                        Button(role: .destructive) { isConfirming = true } label: { Text(verbatim: "Reset all data") }
                            .confirmationDialog(
                                Text(verbatim: "Erase everything Wird keeps on this device?"),
                                isPresented: $isConfirming,
                                titleVisibility: .visible
                            ) {
                                Button(role: .destructive, action: reset) { Text(verbatim: "Erase and close") }
                            }
                    } footer: {
                        Text(verbatim: failure ?? "The app closes. Open it again to start fresh.")
                    }
                }
                .navigationTitle(Text(verbatim: "Debug"))
                .navigationBarTitleDisplayMode(.inline)
            }
            .presentationDetents([.medium])
            .fullScreenCover(isPresented: $isChoosing) { DebugPrograms() }
            .fullScreenCover(isPresented: $isShowingPictures) { DebugPictures() }
        }

        private func name(of program: Program) -> String {
            program.display(arabicUI: corpus.language == .arabic)?.text ?? ""
        }

        private func remind(of entry: MyWirdEntry) async {
            let content = UNMutableNotificationContent()
            content.title = name(of: entry.program)
            content.categoryIdentifier = ReminderDelegate.category
            content.sound = .default
            content.threadIdentifier = entry.program.id.identifierToken
            let texts = HeldTexts(corpus: corpus, notes: notes, openings: openings)
            content.userInfo = await [HeldOpen.key: texts.data(of: [entry])[entry.program.id] ?? Data()]
            try? await UNUserNotificationCenter.current().add(UNNotificationRequest(
                identifier: "debug." + UUID().uuidString, content: content,
                trigger: UNTimeIntervalNotificationTrigger(timeInterval: 5, repeats: false)
            ))
        }

        private func reset() {
            do {
                try database.erase()
            } catch {
                failure = error.localizedDescription
                return
            }
            UserDefaults.standard.removePersistentDomain(forName: Bundle.appIdentifier)
            UserDefaults.standard.synchronize()
            exit(0)
        }
    }

    private struct DebugPrograms: View {
        @Environment(SearchIndex.self) private var index
        @Environment(LibraryStore.self) private var library
        @Environment(\.dismiss) private var dismiss
        @State private var search = ""

        var body: some View {
            NavigationStack {
                List(found) { program in
                    NavigationLink {
                        ReadingScreen(program: program, entry: nil)
                    } label: {
                        ProgramRow(program: program)
                    }
                }
                .listStyle(.plain)
                .overlay {
                    if found.isEmpty {
                        ContentUnavailableView.search(text: search)
                    }
                }
                .searchable(text: $search, placement: .navigationBarDrawer(displayMode: .always))
                .navigationTitle(Text(verbatim: "Read a Program"))
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(role: .close) { dismiss() }
                    }
                }
            }
        }

        private var found: [Program] {
            index.programs(library.programs, matching: search)
        }
    }

    private struct DebugPictures: View {
        @Environment(\.dismiss) private var dismiss

        var body: some View {
            NavigationStack {
                ScrollView {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 2), count: 3), spacing: 2) {
                        ForEach(ProgramPicture.byTheHour, id: \.self) { name in
                            NavigationLink {
                                DebugPicture(name: name)
                            } label: {
                                Color.clear
                                    .aspectRatio(3 / 4, contentMode: .fit)
                                    .overlay { ProgramPicture(named: name).window.resizable().scaledToFill() }
                                    .clipped()
                                    .contentShape(.rect)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(Text(LocalizedStringKey("picture." + name)))
                        }
                    }
                }
                .navigationTitle(Text(verbatim: "Pictures"))
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(role: .close) { dismiss() }
                    }
                }
            }
        }
    }

    private struct DebugPicture: View {
        @State var name: String

        var body: some View {
            TabView(selection: $name) {
                ForEach(ProgramPicture.byTheHour, id: \.self) { name in
                    ProgramPicture(named: name).window.resizable().scaledToFit()
                        .accessibilityLabel(Text(LocalizedStringKey("picture." + name)))
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .navigationTitle(Text(LocalizedStringKey("picture." + name)))
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private extension Notification.Name {
        static let didShake = Notification.Name("debug.didShake")
    }

    extension UIWindow {
        override open func motionEnded(_ motion: UIEvent.EventSubtype, with event: UIEvent?) {
            super.motionEnded(motion, with: event)
            if motion == .motionShake {
                NotificationCenter.default.post(name: .didShake, object: nil)
            }
        }
    }
#endif

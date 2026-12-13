import SwiftUI
import WirdDomain
import WirdStore
import WirdUI

/// Settings over My Wird: the prayer times, the notifications, the app's language, its texts and its version.
struct SettingsView: View {
    @Environment(Corpus.self) private var corpus
    @Environment(MyWirdStore.self) private var myWird
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale

    var body: some View {
        NavigationStack {
            List {
                Group {
                    PrayerTimesSettings()
                    NotificationSettings()
                    language
                    ContentSettings()
                }
                .listRowBackground(Color(.secondarySystemBackground))
                Section {
                    version
                    Credits()
                }
                Section {
                    NavigationLink("Licenses") { Licenses() }
                    GoesOut(title: "Terms of Use", hint: nil, url: "\(corpus.language.site)/terms")
                    GoesOut(title: "Privacy Policy", hint: nil, url: "\(corpus.language.site)/privacy")
                }
                .listRowBackground(Color(.secondarySystemBackground))
            }
            .listStyle(.insetGrouped)
            .listSectionSpacing(20)
            .scrollContentBackground(.hidden)
            .background(Color(.systemBackground))
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { dismiss() }
                }
                UndoRemoval(myWird: myWird, placement: .topBarTrailing)
            }
        }
    }

    private var language: some View {
        Section {
            GoesOut(
                title: "App Language",
                value: Text(verbatim: corpus.language.endonym),
                url: UIApplication.openSettingsURLString
            )
        } header: {
            SettingsHeading(title: "Language")
        }
    }

    private var version: some View {
        let number = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
        let parts = number.split(separator: ".").map { Numerals.string(Int($0) ?? 0, in: locale) }
        let isArabicIndic = Numerals.string(0, in: locale) != "0"
        return Text("Wird \(parts.joined(separator: isArabicIndic ? "٫" : "."))")
            .font(.footnote)
            .foregroundStyle(Color(.secondaryLabel))
            .frame(maxWidth: .infinity)
            .listRowBackground(Color.clear)
    }
}

#if DEBUG
    #Preview("English") {
        SettingsView().models(.bundledPreview(language: .english))
    }

    #Preview("Arabic") {
        SettingsView().models(.bundledPreview(language: .arabic))
            .environment(\.locale, Locale(identifier: "ar"))
            .environment(\.layoutDirection, .rightToLeft)
    }
#endif

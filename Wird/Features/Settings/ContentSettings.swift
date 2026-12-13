import SwiftUI
import WirdDomain
import WirdUI

/// When Wird last asked for newer texts, and a check started by hand.
struct ContentSettings: View {
    @Environment(Corpus.self) private var corpus
    @Environment(\.locale) private var locale
    @State private var isChecking = false
    @State private var failure: LocalizedStringResource?

    var body: some View {
        Section {
            if let checkedAt = corpus.checkedAt {
                LabeledContent(
                    "Last Checked",
                    value: checkedAt.formatted(.dateTime.day().month(.wide).hour().minute().locale(locale))
                )
            }
            Button {
                Task { await check() }
            } label: {
                HStack {
                    Text("Check Now")
                    Spacer()
                    if isChecking {
                        ProgressView().accessibilityLabel(Text("Checking"))
                    }
                }
            }
            .disabled(isChecking)
        } header: {
            SettingsHeading(title: "Content")
        } footer: {
            if let failure {
                Text(failure)
                    .foregroundStyle(Color(.label))
            } else {
                Text("Wird checks for new content every few days.")
            }
        }
    }

    private func check() async {
        isChecking = true
        failure = nil
        failure = switch await corpus.fetchQuran(evenIfRecent: true) {
        case .offline: "Couldn’t check for new content. Connect to the internet, then try again."
        case .failed, .full: "Couldn’t check for new content. Try again in a moment."
        case .kept, .unchanged: nil
        }
        isChecking = false
        if let failure {
            AccessibilityNotification.Announcement(String(localized: failure)).post()
        }
    }
}

/// Whose work the app carries: the names of the translation and of each book are the corpus's own.
struct Credits: View {
    @Environment(Corpus.self) private var corpus
    @Environment(\.locale) private var locale

    var body: some View {
        let translation = corpus.read("The translation's name") { try $0.corpusInfo().quranTranslation }
        let author = corpus.read("The compilation's author") { try $0.collections().first?.author }
        return VStack(alignment: .leading, spacing: 8) {
            Text("Quran data provided by Quran Foundation.")
            if let translation {
                Text("Translation: \(translation)")
            }
            Text(
                """
                Muṣḥaf pages: the Madinah print of the King Fahd Glorious Qur’an Printing Complex, fonts from \
                quran.com.
                """
            )
            Text("Sūrah names and Qur’an signs: fonts from QUL (Tarteel).")
            Text(
                """
                Sūrah banners: the frame traced by quran-ws from the Warsh muṣḥaf of the King Fahd Complex. \
                Names: QUL’s header font, CC BY 4.0, by Naveed Ahmad and Muath Ahmed Ibn-Hassan.
                """
            )
            if let author {
                Text("\(String(localized: "Ḥiṣn al-Muslim", locale: locale)), by \(author)")
            }
        }
        .font(.footnote)
        .foregroundStyle(Color(.secondaryLabel))
        .frame(maxWidth: .infinity, alignment: .leading)
        .listRowBackground(Color.clear)
        .listRowSeparator(.hidden)
    }
}

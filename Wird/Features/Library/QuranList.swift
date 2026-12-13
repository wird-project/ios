import SwiftUI
import WirdDomain

/// The Qurʾān by sūrah, juzʾ or ḥizb, each added whole, or by the āyāt of one sūrah; or found by its name, its number
/// or its words. One the Program already reads from is marked so, and can be added again.
struct QuranList: View {
    let held: [Practice]
    let add: (Practice) -> Void

    @Environment(Corpus.self) private var corpus
    @Environment(SearchIndex.self) private var index
    @Environment(\.locale) private var locale
    @Environment(\.making) private var making
    @State private var list = Cut.surahs
    @State private var juz: [JuzReference] = []
    @State private var hizb: [JuzReference] = []
    @State var search = ""
    @State private var adding: Practice?

    private enum Cut { case surahs, ayat, juz, hizb }

    var body: some View {
        let typed = search.trimmingCharacters(in: .whitespaces)
        let found = typed.isEmpty ? nil : index.texts?.quran.parts(typed, juz: juz, hizb: hizb)
        List {
            if isReading {
                StepHeader(step: 1, question: "Choose what to read", line: "All of it, a juzʾ, a ḥizb or a sūrah.")
            }
            if let found, found.isEmpty {
                EmptyWords(
                    title: "No Results for “\(typed)”",
                    line: isReading
                        ? "Searched the Qur’an only. Check the spelling, or try another word."
                        : """
                        Searched sūrahs, juzʾ, ḥizb and āyāt. Check the spelling, or try another word. To read a juzʾ \
                        a day or the whole Qur’an, choose New Program, then A Qur’an Reading.
                        """
                ) {}
                    .accessibilityElement(children: .combine)
                    .listRowBackground(Color.clear)
            } else if let found {
                results(found, typed: typed)
            } else if typed.isEmpty {
                if isReading {
                    Section { wholeQuran }
                }
                whole
            } else {
                ProgressView().frame(maxWidth: .infinity).listRowBackground(Color.clear)
            }
        }
        .listStyle(.insetGrouped)
        .searchable(
            text: $search,
            placement: .navigationBarDrawer(displayMode: .always),
            prompt: "Sūrah, juzʾ, ḥizb or word"
        )
        .navigationDestination(item: $adding) {
            AddingPage(practice: $0, choosesAyat: (isReading || list == .ayat) && $0.selection.isSurah, add: add)
                .environment(\.making, making)
        }
        .navigationTitle(isReading ? "A Qur’an Reading" : "The Qur’an")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear(perform: readParts)
    }

    private func readParts() {
        juz = corpus.read("The juzʾ") { try $0.juzReferences() } ?? []
        hizb = corpus.read("The ḥizb") { try $0.hizbReferences() } ?? []
    }

    // MARK: - The whole

    private var whole: some View {
        let isUnread = switch list {
        case .surahs, .ayat: corpus.parts.surahs.isEmpty
        case .juz: juz.isEmpty
        case .hizb: hizb.isEmpty
        }
        return Section {
            if isUnread {
                UnreadText(tryAgain: readParts)
            }
            switch list {
            case .surahs, .ayat: ForEach(corpus.parts.surahs, content: surahRow)
            case .juz: ForEach(juz, content: juzRow)
            case .hizb: ForEach(hizb, content: hizbRow)
            }
        } header: {
            VStack(alignment: .leading, spacing: 8) {
                Picker("The Qur’an", selection: $list) {
                    Text("Sūrahs").tag(Cut.surahs)
                    if !isReading {
                        Text("Āyāt").tag(Cut.ayat)
                    }
                    Text("Juzʾ").tag(Cut.juz)
                    Text("Ḥizb").tag(Cut.hizb)
                }
                .pickerStyle(.segmented)
                .controlSize(.large)
                if !isReading {
                    Text(line)
                        .font(.footnote)
                        .foregroundStyle(Color(.secondaryLabel))
                        .padding(.horizontal, 16)
                }
            }
            .textCase(nil)
            .padding(.horizontal, -16)
            .padding(.bottom, 4)
        }
    }

    private var line: LocalizedStringKey {
        switch list {
        case .surahs where making != nil: "A sūrah is read whole. For some of its āyāt, choose Āyāt."
        case .surahs: """
            A sūrah is added whole. For some of its āyāt, choose Āyāt. To read a juzʾ a day or the whole Qur’an, \
            choose New Program, then A Qur’an Reading.
            """
        case .ayat: "Choose a sūrah, then the āyāt to add: one, or several in a row."
        case .juz: """
            A juzʾ is added whole. To read a juzʾ a day or the whole Qur’an, choose New Program, then A Qur’an \
            Reading.
            """
        case .hizb: """
            A ḥizb is added whole. To read a juzʾ a day or the whole Qur’an, choose New Program, then A Qur’an \
            Reading.
            """
        }
    }

    // MARK: - What was typed

    @ViewBuilder private func results(_ found: QuranSearch.Parts, typed: String) -> some View {
        if !found.surahs.isEmpty {
            Section("Sūrahs") { ForEach(found.surahs, content: surahRow) }
        }
        if !found.juz.isEmpty {
            Section("Juzʾ") { ForEach(found.juz, content: juzRow) }
        }
        if !found.hizb.isEmpty {
            Section("Ḥizb") { ForEach(found.hizb, content: hizbRow) }
        }
        ForEach(isReading ? [] : found.hits.bySurah, id: \.first?.id) { hits in
            Section {
                ForEach(hits) { hit in
                    let selection = Selection.quranAyah(ayahID: hit.id)
                    choice(selection) {
                        VStack(alignment: .leading, spacing: 4) {
                            HitRow(hit: hit, typed: typed)
                            if held.contains(where: { $0.selection == selection }) {
                                InThisProgram()
                            }
                        }
                    }
                }
            } header: {
                Text(verbatim: hits[0].ayah.place.ayah.surah.name(in: locale))
            }
        }
    }

    // MARK: - Rows

    private func surahRow(_ surah: MushafSurah) -> some View {
        let length = String(localized: "\(surah.surah.ayahCount) āyāt", locale: locale)
        let detail = Text(verbatim: length)
        let isHeld = holds(surah: surah.id)
        return choice(.quranSurah(surahID: surah.id)) {
            SurahRow(surah: surah.surah, detail: VStack(alignment: .leading, spacing: 2) {
                detail
                if isHeld {
                    InThisProgram()
                }
            }) {
                Text(verbatim: surah.id.written(in: locale))
            }
        }
    }

    private func juzRow(_ part: JuzReference) -> some View {
        partRow(Text("Juzʾ \(part.id.written(in: locale))"), part, .quranJuz(juzID: part.id))
    }

    private func hizbRow(_ part: JuzReference) -> some View {
        partRow(Text("Ḥizb \(part.id.written(in: locale))"), part, .quranHizb(hizbID: part.id))
    }

    private func partRow(_ name: Text, _ part: JuzReference, _ selection: Selection) -> some View {
        let isHeld = held.contains { $0.selection == selection }
        let bounds = Text(verbatim: part.first.range(to: part.last, in: locale))
        return choice(selection) {
            VStack(alignment: .leading, spacing: 2) {
                name.font(.body)
                bounds
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                if isHeld {
                    InThisProgram()
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(.rect)
            .accessibilityElement(children: .combine)
        }
    }

    private var isReading: Bool { making?.isReading == true }

    /// «The Whole Qur’an», read a juzʾ at a time to start with.
    private var wholeQuran: some View {
        choice(.quranSurahRange(startSurahID: 1, count: 114)) {
            HStack(spacing: 12) {
                KindSymbol { Image("QuranTab").renderingMode(.template).resizable().scaledToFit() }
                VStack(alignment: .leading, spacing: 0) {
                    Text("The Whole Qur’an")
                    Text(
                        dotted: "\(Mushaf.surahs.count) sūrahs · \(Mushaf.juz.count) juzʾ · \(Mushaf.pages.count) pages"
                    )
                    .font(.subheadline).foregroundStyle(.secondary)
                }
            }
            .accessibilityElement(children: .combine)
        }
    }

    /// In A Qur'an Reading the whole Qur'an, a juzʾ and a ḥizb start in shares, and a sūrah all of it at once.
    private func choice(_ selection: Selection, @ViewBuilder label: () -> some View) -> some View {
        Button {
            var practice = Practice(adding: selection)
            if isReading {
                practice.share = selection.surahID == nil ? Share.first(of: selection) : .whole
            }
            adding = practice
        } label: {
            label().foregroundStyle(Color(.label))
        }
    }

    /// A sūrah the Program reads from, whole or some of its āyāt. An āyah's id is its sūrah's number times a thousand
    /// and its own.
    private func holds(surah: Int) -> Bool {
        held.contains { practice in
            switch practice.selection {
            case let .quranSurah(id): id == surah
            case let .quranAyah(id): Mushaf.surah(ofAyah: id) == surah
            case let .quranAyahRange(from, through):
                (Mushaf.surah(ofAyah: from) ... Mushaf.surah(ofAyah: through)).contains(surah)
            default: false
            }
        }
    }
}

extension Share {
    /// The share a reading of this starts with: a juzʾ of the whole Qur'an, a ḥizb of a juzʾ, else a page.
    static func first(of selection: Selection) -> Share {
        switch selection {
        case .quranSurahRange: Share(amount: 1, unit: .juz)
        case .quranJuz: Share(amount: 1, unit: .hizb)
        default: Share(amount: 1, unit: .pages)
        }
    }
}

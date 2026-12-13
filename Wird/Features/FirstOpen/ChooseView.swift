import SwiftUI
import WirdDomain

/// «Choose your wird»: every shipped Program under its Collection, a switch each.
struct ChooseView: View {
    @Binding var choices: FirstOpenChoices
    @Binding var isSearching: Bool
    let next: () -> Void

    @Environment(\.locale) private var locale
    @Environment(\.accessibilityVoiceOverEnabled) private var speaks
    @Environment(\.accessibilitySwitchControlEnabled) private var switches
    @State private var search = ""

    private static let shares = [
        Share(amount: 1, unit: .pages), Share(amount: 2, unit: .pages),
        Share(amount: 1, unit: .hizb), Share(amount: 1, unit: .juz),
    ]

    var body: some View {
        ProgramSwitches(includesOwn: false, typed: $search) { program in
            Binding {
                program.id.shippedID.map(choices.programs.contains) ?? false
            } set: { isOn in
                guard let id = program.id.shippedID else { return }
                if isOn {
                    choices.programs.insert(id)
                } else {
                    choices.programs.remove(id)
                }
            }
        } top: {
            if !isSearching {
                Section {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Choose your wird")
                            .stepTitle(.choose)
                        Text("Change it whenever you like.")
                        Button { isSearching = true } label: {
                            ProgramSearchField(text: $search, isOpen: false)
                                .padding(.horizontal, -8)
                                .padding(.vertical, -6)
                                .contentShape(.rect)
                        }
                        .buttonStyle(.plain)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel("Search Programs")
                        .accessibilityAddTraits(.isSearchField)
                    }
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets(top: 0, leading: 16, bottom: 0, trailing: 16))
                    .listRowSeparator(.hidden)
                }
                .listSectionMargins([.top, .horizontal], 0)
            }
            Section("Qur’an") {
                Toggle(isOn: Binding { choices.quran != nil } set: { choices.quran = $0 ? Self.shares[0] : nil }) {
                    QuranReadingRow(detail: Text("Any time of the day"))
                }
                if let share = choices.quran {
                    Picker("Each Day", selection: Binding { share } set: { choices.quran = $0 }) {
                        ForEach(Self.shares, id: \.self) {
                            Text(verbatim: $0.words(in: locale)).tag($0)
                        }
                    }
                    .pickerStyle(.menu)
                }
            }
            if speaks || switches, !isSearching {
                Section {
                    Button("Continue", action: next)
                }
            }
        }
        .optionalBar(edge: .top) {
            if isSearching {
                HStack(spacing: 0) {
                    ProgramSearchField(text: $search, isOpen: true)
                    Button("Cancel", systemImage: "xmark") {
                        search = ""
                        isSearching = false
                    }
                    .labelStyle(.iconOnly)
                    .font(.system(size: 17, weight: .medium))
                    .frame(width: 38, height: 38)
                    .glassEffect(.regular.interactive(), in: .circle)
                    .frame(width: 44, height: 44)
                    .contentShape(.rect)
                    .buttonStyle(.plain)
                    .keyboardShortcut(.cancelAction)
                }
                .padding(.leading, 8)
                .padding(.trailing, 13)
                .padding(.top, -8)
                .padding(.bottom, 8)
            }
        }
        .modifier(StepTop(isOnPicture: false))
        .modifier(StepButton(title: "Continue", isShown: !isSearching, isEnabled: true, action: next))
        .onDisappear { isSearching = false }
    }
}

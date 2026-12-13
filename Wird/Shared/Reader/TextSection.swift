import SwiftUI
import WirdDomain
import WirdUI

/// The text's size, and in English the lines that show.
struct TextSection: View {
    @Binding var arabic: Bool
    @Binding var translation: Bool
    var transliteration: Binding<Bool>?

    @Environment(Corpus.self) private var corpus
    @AppStorage(SettingKey.vibration) private var vibration = Vibration.medium

    private var isEnglish: Bool { corpus.language == .english }

    var body: some View {
        Section {
            LabeledContent("Text Size") { TextSizeButtons() }
            if isEnglish {
                Toggle("Arabic", isOn: $arabic).disabled(arabic && !translation)
                Toggle("Translation", isOn: $translation).disabled(translation && !arabic)
                if let transliteration {
                    Toggle("Transliteration", isOn: transliteration)
                }
            }
            Picker("Vibration", selection: $vibration) {
                ForEach(Vibration.allCases, id: \.self) { Text($0.name).tag($0) }
            }
            .pickerStyle(.menu)
            .tint(.secondary)
            .sensoryFeedback(trigger: vibration) { _, strength in strength.impact(.soft, 0.4) }
        } footer: {
            if isEnglish, arabic != translation {
                Text("One of Arabic and Translation stays on.").foregroundStyle(.primary)
            }
        }
        .listRowBackground(Color(.tertiarySystemFill))
    }
}

/// «Smaller Text» and «Larger Text», a step of the reading's own size each.
struct TextSizeButtons: View {
    @AppStorage(SettingKey.textSize) private var steps = TextSize.system

    var body: some View {
        HStack(spacing: 0) {
            Button("Smaller Text", systemImage: "textformat.size.smaller") { steps -= 1 }
                .disabled(steps <= TextSize.range.lowerBound)
            Divider().frame(height: 16)
            Button("Larger Text", systemImage: "textformat.size.larger") { steps += 1 }
                .disabled(steps >= TextSize.range.upperBound)
        }
        .labelStyle(SizeLabel())
        .buttonStyle(.borderless)
        .tint(.primary)
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .background { Capsule().fill(Color(.tertiarySystemFill)).padding(.vertical, 4) }
    }
}

private struct SizeLabel: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        Label(configuration)
            .labelStyle(.iconOnly)
            .frame(width: 52, height: 44)
            .contentShape(.rect)
    }
}

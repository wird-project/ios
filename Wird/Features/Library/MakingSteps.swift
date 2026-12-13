import SwiftUI
import WirdDomain

/// Set while One Dhikr or Duʿāʾ or A Qur'an Reading chooses its text: Add Practice's pages are then their first two
/// steps.
struct Making {
    /// A Qur'an Reading, read whole or in shares, rather than One Dhikr or Duʿāʾ.
    let isReading: Bool
    /// Where it is kept unless the reader chooses another; from My Wird none.
    let collection: ContentID?
    let make: (ProgramDraft) -> Void

    var title: LocalizedStringKey { isReading ? "A Qur’an Reading" : "One Dhikr or Duʿāʾ" }
}

extension EnvironmentValues {
    @Entry var making: Making?
}

/// «Step 2 of 3», what the step asks as a heading, and its line.
struct StepHeader: View {
    let step: Int
    let question: LocalizedStringKey
    var line: LocalizedStringKey?

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            VStack(alignment: .leading, spacing: 4) {
                Text("step \(step) \(3)")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.secondary)
                Text(question)
                    .font(.title.bold())
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            if let line {
                Text(line)
            }
        }
        .listRowBackground(Color.clear)
        .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 8, trailing: 16))
    }
}

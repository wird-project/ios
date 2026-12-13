import SwiftUI
import WirdDomain
import WirdUI

/// How much of a reading in shares is read each time, and how many readings that makes. It starts from the beginning
/// of what it reads.
struct ShareSection: View {
    @Binding var practice: Practice

    @Environment(Corpus.self) private var corpus
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var textSize
    @State private var typed = ""
    @FocusState private var isTyping: Bool

    var body: some View {
        if let share = practice.share, share.isPaced {
            let range = corpus.sharedRange(of: practice.selection, by: share)
            Section {
                let isLarge = textSize.isAccessibilitySize
                let row = isLarge
                    ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
                    : AnyLayout(HStackLayout(spacing: 8))
                row {
                    Text("Each Time").accessibilityHidden(true)
                    if !isLarge {
                        Spacer()
                    }
                    HStack(spacing: 8) {
                        TextField("Each Time", text: $typed)
                            .keyboardType(.numberPad)
                            .focused($isTyping)
                            .accessibilityLabel(Text("Each Time"))
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .frame(width: isLarge ? 112 : 56)
                            .background(.fill.tertiary, in: .rect(cornerRadius: Corner.picture))
                        Picker("Each Time", selection: Binding { share.unit } set: { unit in
                            let range = corpus.sharedRange(of: practice.selection, by: Share(amount: 1, unit: unit))
                            practice.share = Share(amount: min(share.amount, range?.units ?? 1), unit: unit)
                        }) {
                            Text("unit.juz").tag(Share.Unit.juz)
                            Text("unit.hizb").tag(Share.Unit.hizb)
                            Text("unit.pages").tag(Share.Unit.pages)
                            Text("unit.ayat").tag(Share.Unit.ayat)
                        }
                        .labelsHidden()
                        .fixedSize()
                    }
                }
            } footer: {
                if let range {
                    Text(plan(share, readings: range.shares(after: nil).count))
                }
            }
            .onAppear(perform: showAmount)
            .onChange(of: share) {
                if !isTyping {
                    showAmount()
                }
            }
            .onChange(of: typed) {
                if isTyping, let amount = Numerals.value(typed), amount > 0 {
                    practice.share = Share(amount: min(amount, range?.units ?? 1), unit: share.unit)
                }
            }
            .onChange(of: isTyping) {
                if !isTyping {
                    showAmount()
                }
            }
        }
    }

    /// The field shows the amount kept once the reader leaves it.
    private func showAmount() {
        typed = Numerals.string(practice.share?.amount ?? 1, in: locale)
    }

    private func plan(_ share: Share, readings: Int) -> String {
        let amount = share.amount(in: locale)
        return practice.selection.isWholeQuran
            ? String(localized: "plan.khatm \(amount) \(readings)", locale: locale)
            : String(localized: "plan.part \(amount) \(readings)", locale: locale)
    }
}

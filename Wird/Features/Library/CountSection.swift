import SwiftUI
import WirdDomain
import WirdUI

/// How many times it is said: once, or counted to a number and maybe past it.
struct CountSection: View {
    @Binding var practice: Practice

    @Environment(\.locale) private var locale
    @State private var typed = ""
    @FocusState private var isTyping: Bool

    var body: some View {
        sections
            .onAppear(perform: showCount)
            .onChange(of: practice.goal) {
                if !isTyping {
                    showCount()
                }
            }
            .onChange(of: typed) {
                if isTyping, let goal = practice.goal {
                    practice.goal = Goal.typed(Numerals.value(typed), over: goal)
                }
            }
            .onChange(of: isTyping) {
                if !isTyping {
                    showCount()
                }
            }
    }

    @ViewBuilder private var sections: some View {
        Section {
            Toggle("Repeat", isOn: Binding { practice.goal != nil } set: {
                practice.goal = $0 ? Goal(count: 1, open: false) : nil
            })
        } footer: {
            Text(
                "With Repeat on, each tap on the text counts one, up to the number you set. Off, one tap completes it."
            )
        }
        if let goal = practice.goal {
            let number = goal.count ?? 1
            Section {
                HStack {
                    Text("Count").accessibilityHidden(true)
                    Spacer()
                    TextField("Count", text: $typed)
                        .keyboardType(.numberPad)
                        .focused($isTyping)
                        .accessibilityLabel(Text("Count"))
                        .multilineTextAlignment(.trailing)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .frame(width: 88)
                        .background(.fill.tertiary, in: .rect(cornerRadius: Corner.picture))
                }
                Toggle("Go Past It", isOn: Binding { isPast } set: {
                    practice.goal = Goal(count: number, open: $0)
                })
            } footer: {
                Text("With Go Past It on, the count goes on after \(number).")
            }
        }
    }

    /// The field shows the number kept once the reader leaves it.
    private func showCount() {
        typed = Numerals.string(practice.goal?.count ?? 1, in: locale)
    }

    /// One counted with no number to reach, as an older version kept it, goes past its one.
    private var isPast: Bool { practice.goal?.open == true || practice.goal?.count == nil }
}

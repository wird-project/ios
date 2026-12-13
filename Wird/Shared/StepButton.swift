import SwiftUI
import WirdDomain

extension EnvironmentValues {
    /// The first open is ending: its buttons wait, Continue with a spinner.
    @Entry var isFinishing = false
}

/// Continue, Next and Make Program, pinned at the foot of a step.
struct StepButton: ViewModifier {
    let title: LocalizedStringKey
    var isShown = true
    let isEnabled: Bool
    let action: () -> Void
    @Environment(\.isFinishing) private var isFinishing

    func body(content: Content) -> some View {
        content.optionalBar(edge: .bottom) {
            if isShown {
                Button(action: action) {
                    Text(title)
                        .foregroundStyle(
                            isEnabled ? AnyShapeStyle(Color(.systemBackground)) : AnyShapeStyle(.secondary)
                        )
                        .opacity(isFinishing ? 0 : 1)
                        .overlay {
                            if isFinishing {
                                ProgressView()
                            }
                        }
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.glassProminent)
                .controlSize(.large)
                .disabled(!isEnabled || isFinishing)
                .padding(.horizontal, 16)
                .padding(.bottom, 12)
            }
        }
    }
}

#if DEBUG
    #Preview("English", traits: .english) {
        Color.clear.modifier(StepButton(title: "Continue", isEnabled: true) {})
    }
#endif

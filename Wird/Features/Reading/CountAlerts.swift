import SwiftUI
import WirdDomain

/// Asked before a count already reached goes back to 0.
struct RestartAlert: ViewModifier {
    @Binding var isPresented: Bool
    let restart: () -> Void

    func body(content: Content) -> some View {
        content.alert("Restart Count?", isPresented: $isPresented) {
            Button("Cancel", role: .cancel) {}
            Button("Restart", role: .destructive, action: restart)
        } message: {
            Text("The count goes back to 0, and this Practice is no longer complete.")
        }
    }
}

/// Another number for a Practice of the reader's own.
struct CountAlert: ViewModifier {
    @Binding var isPresented: Bool
    /// The number it has now.
    let number: Int?
    let isComplete: Bool
    let change: (Int) -> Void

    @Environment(\.locale) private var locale
    @State private var typed = ""

    private var chosen: Int? { Numerals.value(typed).flatMap { Goal.counts.contains($0) ? $0 : nil } }

    func body(content: Content) -> some View {
        content
            .alert("Change Count", isPresented: $isPresented) {
                TextField("Change Count", text: $typed, prompt: Text(verbatim: "")).keyboardType(.numberPad)
                Button("Cancel", role: .cancel) {}
                Button("Done") { chosen.map(change) }
                    .keyboardShortcut(.defaultAction)
                    .disabled(chosen == nil)
            } message: {
                isComplete ? Text("The new count applies from next time.") : Text("The new count applies from now on.")
            }
            .onChange(of: isPresented) {
                if isPresented {
                    typed = number?.written(in: locale) ?? ""
                }
            }
    }
}

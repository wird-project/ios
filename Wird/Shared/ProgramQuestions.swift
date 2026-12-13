import SwiftUI

extension View {
    /// Asked before a Program of the reader's own is deleted.
    func deleteProgramQuestion(_ name: String, isAsked: Binding<Bool>, delete: @escaping () -> Void) -> some View {
        confirmationDialog(Text("Delete “\(name)”?"), isPresented: isAsked, titleVisibility: .visible) {
            Button("Delete Program", role: .destructive, action: delete)
        } message: {
            Text("""
            Its Practices and its History are deleted too, and it is removed from My Wird. Your Notes stay in Notes. \
            This can’t be undone.
            """)
        }
    }

    /// Asked before a Program goes out of My Wird, and its reminder with it.
    func removeFromMyWirdQuestion(_ name: String, isAsked: Binding<Bool>, remove: @escaping () -> Void) -> some View {
        confirmationDialog(Text("Remove “\(name)” from My Wird?"), isPresented: isAsked, titleVisibility: .visible) {
            Button("Remove from My Wird", role: .destructive, action: remove)
        } message: {
            Text("Its reminder is removed too. “\(name)” stays in the Library.")
        }
    }
}

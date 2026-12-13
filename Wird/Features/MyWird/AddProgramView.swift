import SwiftUI
import WirdDomain
import WirdStore

/// Every Program under its Collection, a switch each: on means in My Wird, and it saves at once.
struct AddProgramView: View {
    /// Opens the New Program page; without it the list has no «New Program».
    var newProgram: (() -> Void)?

    @Environment(MyWirdStore.self) private var myWird
    @Environment(Reminders.self) private var reminders
    @Environment(\.dynamicTypeSize) private var textSize
    @Environment(\.dismiss) private var dismiss

    @State private var path: [LibraryPlace] = []

    var body: some View {
        NavigationStack(path: $path) {
            switches
                .libraryPages { path.append($0) }
                .navigationTitle("Add Program")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(role: .close) { dismiss() }
                    }
                }
        }
    }

    private func go(to program: ContentID) {
        path.append(.program(program))
    }

    private var switches: some View {
        ProgramSwitches(includesOwn: true, goTo: go) { program in
            Binding {
                myWird.entries.contains { $0.programID == program.id }
            } set: { isOn in
                if isOn {
                    reminders.addToMyWird(program)
                } else {
                    for entry in myWird.entries where entry.programID == program.id {
                        myWird.remove(entry.id)
                    }
                }
            }
        } top: {
            if let newProgram {
                Section {
                    Button(action: newProgram) {
                        AddProgramButton.row("New Program", hasPicture: !textSize.isAccessibilitySize)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}

#if DEBUG
    #Preview {
        AddProgramView {}.models(.withMyWird([2701, 2702]))
    }
#endif

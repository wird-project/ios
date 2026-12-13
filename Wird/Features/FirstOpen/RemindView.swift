import SwiftUI
import WirdDomain

/// «A gentle word when it’s time»: the chosen Programs that have a time, a reminder each, all on.
struct RemindView: View {
    @Binding var choices: FirstOpenChoices
    let programs: [Program]
    let next: () -> Void

    @Environment(Reminders.self) private var reminders
    @Environment(\.locale) private var locale

    private static let picture = ProgramPicture(named: "dome-sunset")

    var body: some View {
        StepPage(picture: Self.picture) { screen, isShaded in
            VStack(alignment: .leading, spacing: 10) {
                Text("A gentle word when it’s time")
                    .stepTitle(.remind)
                Text("Wird reminds you when each one begins. Turn off any you don’t want.")
                    .foregroundStyle(.white.opacity(0.85))
                VStack(spacing: 0) {
                    if choices.quran != nil {
                        row($choices.isQuranQuiet) {
                            QuranReadingRow(detail: Text("At \(PrayerAnchor.fajr.name(in: ReaderStrings(locale)))"))
                        }
                    }
                    ForEach(programs) { program in
                        if choices.quran != nil || program.id != programs.first?.id {
                            Divider().padding(.leading, 76)
                        }
                        row(isQuiet(program)) {
                            ProgramRow(program: program, detail: program.schedule.map {
                                $0.start(in: locale) ?? Text(verbatim: TimeWords(locale).hours($0))
                            })
                        }
                    }
                }
                .background(.black.opacity(0.4))
                .frost(StepGround(picture: Self.picture, isShaded: isShaded).blur(radius: 30), on: screen)
                .tint(.accentColor)
                if reminders.permission.state == .notDetermined {
                    Text("Next, your phone asks to send notifications.")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.85))
                        .opacity(choices.reminds(among: programs) ? 1 : 0)
                }
            }
        }
        .modifier(StepButton(title: "Continue", isEnabled: true, action: next))
        .environment(\.colorScheme, .dark)
    }

    private func row(_ isQuiet: Binding<Bool>, @ViewBuilder label: () -> some View) -> some View {
        Toggle(isOn: Binding { !isQuiet.wrappedValue } set: { isQuiet.wrappedValue = !$0 }, label: label)
            .padding(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
            .frame(minHeight: 64)
    }

    private func isQuiet(_ program: Program) -> Binding<Bool> {
        Binding {
            choices.isQuiet(program)
        } set: { isQuiet in
            guard let id = program.id.shippedID else { return }
            if isQuiet {
                choices.quiet.insert(id)
            } else {
                choices.quiet.remove(id)
            }
        }
    }
}

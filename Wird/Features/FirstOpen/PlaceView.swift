import SwiftUI

/// «Your wird, each part at its time»: Continue opens iPhone's question about location, and its answer goes on.
struct PlaceView: View {
    let next: (LocationAuthorization) -> Void

    @Environment(PlaceAndTimes.self) private var times
    @State private var isAsking = false

    var body: some View {
        StepPage(picture: ProgramPicture(named: "w-green-dome")) { _, _ in
            VStack(alignment: .leading, spacing: 10) {
                Text("Your wird, each part at its time")
                    .stepTitle(.place)
                Text("""
                Wird uses your location to find when morning, evening and each prayer begin, so your wird is ready at \
                the right moment.
                """)
                .foregroundStyle(.white.opacity(0.85))
                Label("Your location stays on this phone.", systemImage: "lock.fill")
                    .labelStyle(PrivacyLabel())
                if isAsking || times.location.authorization == .notDetermined {
                    Text("""
                    Next, your phone asks for your location. Without it, Wird can’t show prayer times or remind you.
                    """)
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.85))
                }
            }
        }
        .modifier(StepButton(title: "Continue", isEnabled: true) {
            let location = times.location
            guard !isAsking else { return }
            if location.authorization == .notDetermined {
                isAsking = true
                location.requestAccess()
            } else {
                next(location.authorization)
            }
        })
        .environment(\.colorScheme, .dark)
        .onChange(of: times.location.authorization) { _, answer in
            if isAsking, answer != .notDetermined {
                isAsking = false
                next(answer)
            }
        }
    }
}

private struct PrivacyLabel: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 6) {
            configuration.icon.fontWeight(.semibold)
            configuration.title
        }
        .font(.subheadline)
        .foregroundStyle(.white.opacity(0.85))
        .padding(.top, 2)
    }
}

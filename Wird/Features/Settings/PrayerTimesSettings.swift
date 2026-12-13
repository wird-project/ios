import SwiftUI
import WirdDomain
import WirdStore
import WirdUI

/// What the prayer times are worked out from, and today's as they come out.
struct PrayerTimesSettings: View {
    @Environment(PlaceAndTimes.self) private var times
    @Environment(PrayerSettingsStore.self) private var settings

    var body: some View {
        prayerTimes
        if let today {
            Section {
                TodaysTimes(day: today)
            } footer: {
                VStack(alignment: .leading, spacing: 8) {
                    if today.isOfLatitude45 {
                        Text(
                            """
                            At this time of year the sun doesn’t rise or set here, or only just, so these are the \
                            times of latitude \(45)°.
                            """
                        )
                    }
                    footnote
                }
            }
        } else if !isLocationOn {
            Section {
                if times.location.authorization == .notDetermined {
                    Button("Turn On Location") { times.location.requestAccess() }
                } else {
                    GoesOut(title: "Open iPhone Settings", url: UIApplication.openSettingsURLString)
                }
            } footer: {
                footnote
            }
        }
    }

    private var isLocationOn: Bool { times.location.authorization == .authorized }

    private var today: PrayerDay? {
        times.context.flatMap {
            AdhanPrayerTimes().prayerDay(on: .now, at: $0.coordinate, using: $0.parameters, in: $0.timeZone)
        }
    }

    private var prayerTimes: some View {
        Section {
            LabeledContent("Location") {
                if isLocationOn {
                    Text("settings.location-on")
                } else {
                    Text("settings.location-off").foregroundStyle(Color(.label))
                }
            }
            menu("Method", selection: parameter(\.method), shown: Text(methodName(settings.parameters.method))) {
                ForEach(CalculationMethodID.allCases.filter { $0 != .custom }, id: \.self) {
                    Text(methodName($0)).tag($0)
                }
                Divider()
                Text(methodName(.custom)).tag(CalculationMethodID.custom)
            }
            if settings.parameters.method == .custom {
                AngleRow(title: "Fajr Angle", angle: angle(\.fajr))
                AngleRow(title: "Isha Angle", angle: angle(\.isha))
            }
            menu("Asr", selection: parameter(\.madhhab), shown: Text(asrName(settings.parameters.madhhab))) {
                ForEach(AsrMadhhab.allCases, id: \.self) { Text(asrName($0)).tag($0) }
            }
            menu(
                "High Latitudes", selection: parameter(\.highLatitudeRule),
                shown: Text(latitudeName(settings.parameters.highLatitudeRule))
            ) {
                Text(latitudeName(nil)).tag(HighLatitudeRule?.none)
                ForEach(HighLatitudeRule.allCases, id: \.self) { Text(latitudeName($0)).tag(Optional($0)) }
            }
        } header: {
            SettingsHeading(title: "Prayer Times")
        } footer: {
            if isLocationOn, today == nil {
                footnote
            }
        }
    }

    @ViewBuilder private var footnote: some View {
        if !isLocationOn {
            Text("Prayer times depend on where you are. Turn on location to see them and be reminded.")
        } else if settings.parameters.method == .custom {
            Text("Fajr and Isha begin when the sun is this many degrees below the horizon.")
        } else {
            Text(
                """
                Wird starts with the Muslim World League method. Compare today’s times with your masjid’s, and \
                change the method if they differ.
                """
            )
        }
    }

    private func parameter<Value>(_ key: WritableKeyPath<PrayerParameters, Value>) -> Binding<Value> {
        Binding { settings.parameters[keyPath: key] } set: {
            var parameters = settings.parameters
            parameters[keyPath: key] = $0
            settings.set(parameters)
        }
    }

    private func angle(_ key: WritableKeyPath<TwilightAngles, Double>) -> Binding<Double> {
        Binding { settings.parameters.customAngles[keyPath: key] } set: {
            var angles = settings.parameters.customAngles
            angles[keyPath: key] = $0
            parameter(\.customAngles).wrappedValue = TwilightAngles(fajr: angles.fajr, isha: angles.isha)
        }
    }

    private func menu(
        _ title: LocalizedStringKey, selection: Binding<some Hashable>, shown: Text,
        @ViewBuilder choices: () -> some View
    ) -> some View {
        Menu {
            Picker(title, selection: selection, content: choices)
        } label: {
            PopUpRow(title: Text(title), value: shown)
        }
        .tint(Color(.secondaryLabel))
    }

    // MARK: - What each choice is called

    private func methodName(_ method: CalculationMethodID) -> LocalizedStringKey {
        Self.methods[method] ?? ""
    }

    static let methods: [CalculationMethodID: LocalizedStringKey] = [
        .muslimWorldLeague: "Muslim World League",
        .egyptian: "Egyptian General Authority of Survey",
        .karachi: "University of Islamic Sciences, Karachi",
        .ummAlQura: "Umm al-Qura University, Makkah",
        .dubai: "Dubai",
        .moonsightingCommittee: "Moonsighting Committee Worldwide",
        .northAmerica: "Islamic Society of North America",
        .kuwait: "Kuwait",
        .qatar: "Qatar",
        .singapore: "Singapore",
        .tehran: "University of Tehran",
        .turkey: "Diyanet, Türkiye",
        .custom: "Your Own Angles",
    ]

    private func asrName(_ madhhab: AsrMadhhab) -> LocalizedStringKey {
        switch madhhab {
        case .standard: "Shāfiʿī, Mālikī, Ḥanbalī"
        case .hanafi: "Ḥanafī"
        }
    }

    private func latitudeName(_ rule: HighLatitudeRule?) -> LocalizedStringKey {
        switch rule {
        case nil: "Automatic"
        case .middleOfTheNight: "Middle of the Night"
        case .seventhOfTheNight: "Seventh of the Night"
        case .twilightAngle: "Twilight Angle"
        }
    }
}

/// Today's five times, in five columns where they stand whole beside each other, or one prayer a line.
struct TodaysTimes: View {
    let day: PrayerDay

    private static let prayers: [(name: LocalizedStringKey, time: KeyPath<PrayerDay, Date>)] = [
        ("Fajr", \.fajr), ("Dhuhr", \.dhuhr), ("Asr", \.asr), ("Maghrib", \.maghrib), ("Isha", \.isha),
    ]

    var body: some View {
        ViewThatFits(in: .horizontal) {
            columns(.body)
            columns(.subheadline)
            columns(.footnote)
            lines(AnyLayout(HStackLayout()))
            lines(AnyLayout(VStackLayout(alignment: .leading, spacing: 0)))
        }
    }

    private func columns(_ font: Font) -> some View {
        HStack(spacing: 8) {
            ForEach(Self.prayers, id: \.time) { prayer in
                VStack(spacing: 2) {
                    Text(prayer.name).font(.footnote).foregroundStyle(Color(.secondaryLabel))
                    time(prayer.time).font(font)
                }
                .fixedSize()
                .frame(maxWidth: .infinity)
                .accessibilityElement(children: .combine)
            }
        }
        .padding(.vertical, 4)
    }

    private func lines(_ layout: AnyLayout) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            ForEach(Self.prayers, id: \.time) { prayer in
                layout {
                    Text(prayer.name).foregroundStyle(Color(.secondaryLabel))
                    Spacer(minLength: 0)
                    time(prayer.time)
                }
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityElement(children: .combine)
            }
        }
    }

    private func time(_ time: KeyPath<PrayerDay, Date>) -> some View {
        Text(day[keyPath: time], format: .dateTime.hour().minute()).fixedSize()
    }
}

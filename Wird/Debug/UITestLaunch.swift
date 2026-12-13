import Foundation
import UIKit
import WirdUI

#if DEBUG
    enum UITestLaunch {
        static let isolationArgument = "-uiTesting"
        private static let suite = "uiTesting"
        static let selectProgramsArgument = "-selectPrograms"
        static let saidArgument = "-said"
        static let begunArgument = "-begun"
        static let historyArgument = "-history"
        static let coordinateArgument = "-coordinate"
        /// Gives a Program of My Wird its reminder, which comes just after the app is left.
        static let remindArgument = "-remind"
        static let readInSharesArgument = "-readInShares"
        static let lastMonthArgument = "-lastMonth"
        static let notesArgument = "-notes"
        static let bookmarksArgument = "-bookmarks"
        static let firstOpenArgument = "-firstOpen"
        /// Leaves the first open at the step it was left on.
        static let firstOpenGoesOnArgument = "-firstOpenGoesOn"
        /// Starts the first open afresh at a step, with `-firstOpenChose` the Programs chosen: stored, so it can go on.
        static let firstOpenAtArgument = "-firstOpenAt"
        static let firstOpenChoseArgument = "-firstOpenChose"
        /// Stands as though the Qurʾān were still on its way: «0.4», «offline», «failed» or «full».
        static let quranWaitArgument = "-quranWait"

        /// How many times the reader's data does not open.
        static let failsToOpenArgument = "-failsToOpen"
        /// Every save fails, as on a full phone.
        static let savesNothingArgument = "-savesNothing"

        static var failuresToOpen: Int {
            isIsolated ? value(after: failsToOpenArgument).flatMap { Int($0) } ?? 0 : 0
        }

        static var savesNothing: Bool {
            isIsolated && ProcessInfo.processInfo.arguments.contains(savesNothingArgument)
        }

        static var isIsolated: Bool {
            ProcessInfo.processInfo.arguments.contains(isolationArgument)
        }

        static var selectedProgramIDs: [Int] { numbers(after: selectProgramsArgument) }

        static var saidProgramIDs: [Int] { numbers(after: saidArgument) }

        static var begunProgramIDs: [Int] { numbers(after: begunArgument) }

        static var remindedProgramID: Int? { numbers(after: remindArgument).first }

        static var quranWait: QuranWait? {
            guard isIsolated, let value = value(after: quranWaitArgument) else { return nil }
            return switch value {
            case "offline": .offline
            case "failed": .failed
            case "full": .full
            default: .loading(Double(value) ?? 0)
            }
        }

        /// How many juzʾ of a reading in shares are read, where there is one.
        static var juzRead: Int? { isIsolated ? value(after: readInSharesArgument).flatMap { Int($0) } : nil }

        /// Whether that reading was read last month and left there.
        static var isLastMonth: Bool { isIsolated && ProcessInfo.processInfo.arguments.contains(lastMonthArgument) }

        static var writesNotes: Bool { isIsolated && ProcessInfo.processInfo.arguments.contains(notesArgument) }

        /// The āyāt bookmarked, the last one the newest.
        static var bookmarkedAyahIDs: [Int] { numbers(after: bookmarksArgument) }

        static var keepsHistory: Bool { isIsolated && ProcessInfo.processInfo.arguments.contains(historyArgument) }

        private static func numbers(after argument: String) -> [Int] {
            guard isIsolated, let raw = value(after: argument) else { return [] }
            return raw.split(separator: ",").compactMap { Int($0.trimmingCharacters(in: .whitespaces)) }
        }

        /// The settings of a UI test, empty unless it goes on with what the one before left. `nil` in any other launch.
        static func settings() -> UserDefaults? {
            guard isIsolated, let settings = UserDefaults(suiteName: suite) else { return nil }

            UIView.setAnimationsEnabled(false)
            let arguments = ProcessInfo.processInfo.arguments
            guard !arguments.contains(firstOpenGoesOnArgument) else { return settings }
            settings.removePersistentDomain(forName: suite)
            if arguments.contains(firstOpenArgument) || arguments.contains(firstOpenAtArgument) {
                settings.set(value(after: firstOpenAtArgument), forKey: SettingKey.firstOpen)
                if value(after: firstOpenChoseArgument) != nil {
                    var choices = FirstOpenChoices()
                    choices.programs = Set(numbers(after: firstOpenChoseArgument))
                    settings.set(choices.kept, forKey: SettingKey.firstOpenChoices)
                }
            } else {
                settings.set(FirstOpenStep.done.rawValue, forKey: SettingKey.firstOpen)
            }
            if let raw = value(after: coordinateArgument) {
                let parts = raw.split(separator: ",").compactMap { Double($0.trimmingCharacters(in: .whitespaces)) }
                if parts.count == 2 {
                    settings.set(parts[0], forKey: SettingKey.latitude)
                    settings.set(parts[1], forKey: SettingKey.longitude)
                }
            }
            return settings
        }

        private static func value(after argument: String) -> String? {
            let arguments = ProcessInfo.processInfo.arguments
            guard let index = arguments.firstIndex(of: argument), index + 1 < arguments.count else {
                return nil
            }
            return arguments[index + 1]
        }
    }
#endif

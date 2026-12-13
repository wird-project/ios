import Foundation
import Observation
import WirdUI

/// The juzʾ the reader folded in the lists of sūrahs and of quarters, kept in the settings. Every place that shows such
/// a list reads them here.
@Observable
final class FoldedJuz {
    @ObservationIgnored private let settings: UserDefaults
    /// A bit for each juzʾ.
    private var folded: [MushafList: Int]

    init(settings: UserDefaults) {
        self.settings = settings
        folded = [
            .surahs: settings.integer(forKey: SettingKey.foldedSurahs),
            .juz: settings.integer(forKey: SettingKey.foldedJuz),
        ]
    }

    func holds(_ juz: Int, in list: MushafList) -> Bool {
        folded[list, default: 0] & (1 << juz) != 0
    }

    func toggle(_ juz: Int, in list: MushafList) {
        folded[list, default: 0] ^= 1 << juz
        settings.set(folded[list], forKey: list == .surahs ? SettingKey.foldedSurahs : SettingKey.foldedJuz)
    }
}

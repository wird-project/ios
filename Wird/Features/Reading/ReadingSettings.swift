import SwiftUI
import WirdDomain
import WirdUI

/// Themes & Settings: how the reading screen looks and answers. Every change shows at once.
struct ReadingSettings: View {
    let programPicture: ProgramPicture

    @AppStorage(SettingKey.arabic) private var arabic = true
    @AppStorage(SettingKey.translation) private var translation = true
    @AppStorage(SettingKey.transliteration) private var transliteration = true
    @AppStorage(SettingKey.ground) private var ground = ReadingGround.automatic
    @AppStorage(SettingKey.programView) private var mode = ReadingMode.ofPrograms
    @AppStorage(SettingKey.moveToNext) private var movesOn = false

    var body: some View {
        ThemesSheet(
            mode: $mode,
            ground: $ground,
            choices: ReadingGround.ofTheReadingScreen,
            programPicture: programPicture
        ) {
            TextSection(arabic: $arabic, translation: $translation, transliteration: $transliteration)
            if mode == .scroll {
                Section {
                    Toggle("reading-themes-settings.move-to-next", isOn: $movesOn)
                }
                .listRowBackground(Color(.tertiarySystemFill))
            }
        }
    }
}

#if DEBUG
    #Preview {
        ReadingPreview(mode: .scroll) { opening, models in
            Color.clear.sheet(isPresented: .constant(true)) {
                ReadingSettings(programPicture: models.pictures.picture(of: opening.program)).models(models)
            }
        }
    }
#endif

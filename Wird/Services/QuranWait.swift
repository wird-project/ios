/// Where the Qurʾān stands while there is none on the phone.
enum QuranWait: Equatable {
    case loading(Double), offline, failed, full

    /// Whether the app opens without a Qurʾān: only a Debug build does, which a contributor may make without one.
    static var isPassedOver: Bool {
        #if DEBUG
            UITestLaunch.quranWait == nil
        #else
            false
        #endif
    }
}

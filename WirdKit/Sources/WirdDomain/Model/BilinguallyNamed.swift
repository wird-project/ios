import Foundation

/// Something carrying up to two names of its own — one Latin, one Arabic — of which a chrome shows one.
public protocol BilinguallyNamed {
    var name: String? { get }
    var arabicName: String? { get }
}

public extension BilinguallyNamed {
    /// `nil` when both columns hold the same string — printing both fakes a translation.
    var latinName: String? {
        let latin = statedName
        return latin == statedArabicName ? nil : latin
    }

    /// The name for the current UI language, and whether it is Arabic.
    func display(arabicUI: Bool) -> (text: String, isArabic: Bool)? {
        if !arabicUI, let latinName {
            return (latinName, false)
        }
        if let statedArabicName {
            return (statedArabicName, true)
        }
        if let statedName {
            return (statedName, false)
        }
        return nil
    }

    private var statedName: String? { name?.isEmpty == false ? name : nil }

    private var statedArabicName: String? { arabicName?.isEmpty == false ? arabicName : nil }
}

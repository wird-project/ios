import Foundation

/// Where an āyah stands in the print.
public struct MushafPlace: Identifiable, Sendable, Equatable {
    /// The āyah that stands there.
    public let ayah: AyahReference
    /// 1…604.
    public let page: Int
    /// 1…30.
    public let juz: Int

    public var id: Int { ayah.id }

    public init(ayah: AyahReference, page: Int, juz: Int) {
        self.ayah = ayah
        self.page = page
        self.juz = juz
    }
}

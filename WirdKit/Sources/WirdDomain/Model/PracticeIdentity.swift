/// The corpus text a Practice's Selection resolves to.
public enum PracticeIdentity: Equatable, Sendable {
    case dhikr(DhikrText)
    case span(SpanLabel)
    case note(NoteText)
    case unresolved

    /// `notes` is `nil` wherever the reader's own store cannot be opened, and a Note then resolves to `.unresolved`.
    public static func resolve(
        _ selection: Selection,
        using reader: any CorpusReading,
        notes: (any NotesReading)?
    ) throws -> PracticeIdentity {
        if case let .dhikr(dhikrID) = selection {
            guard let text = try reader.dhikr(id: dhikrID) else { return .unresolved }
            return .dhikr(text)
        }
        if case let .note(noteID) = selection {
            guard let notes, let text = try notes.note(id: noteID) else { return .unresolved }
            return .note(text)
        }
        guard let label = try SpanLabel.resolve(selection, using: reader) else { return .unresolved }
        return .span(label)
    }
}

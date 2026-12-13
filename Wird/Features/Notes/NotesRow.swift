import Foundation
import SwiftUI
import WirdDomain

/// A row of My Notes: the Sets and the Notes in them, as they are read, put in order or searched.
enum NotesRow: Identifiable, Equatable {
    case set(NoteSet)
    case note(NoteText)
    case empty(NoteSet)
    case add(NoteSet)
    case total(Int)
    case found(NoteSet, Int)
    case hit(NoteText)

    var id: String {
        switch self {
        case let .set(set): "set \(set.id)"
        case let .note(note): "note \(note.id)"
        case let .empty(set): "empty \(set.id)"
        case let .add(set): "add \(set.id)"
        case .total: "total"
        case let .found(set, _): "found \(set.id)"
        case let .hit(note): "hit \(note.id)"
        }
    }

    /// Every Set with its Notes. A Set with none says so, and each ends with «New Note», but while they are put in
    /// order.
    static func all(_ sets: [(set: NoteSet, notes: [NoteText])], isEditing: Bool) -> [NotesRow] {
        sets.flatMap { set, notes -> [NotesRow] in
            let rows = notes.map(NotesRow.note)
            return isEditing ? [.set(set)] + rows : [.set(set)] + (rows.isEmpty ? [.empty(set)] : rows) + [.add(set)]
        }
    }

    /// How many Notes say what was typed, then they, Set by Set. Empty where none does.
    static func found(_ typed: String, in sets: [(set: NoteSet, notes: [NoteText])]) -> [NotesRow] {
        let query = SearchQuery(typed)
        let found = sets.map { (set: $0.set, notes: $0.notes.saying(query)) }.filter { !$0.notes.isEmpty }
        guard !found.isEmpty else { return [] }
        return [.total(found.map(\.notes.count).reduce(0, +))]
            + found.flatMap { set, notes in [.found(set, notes.count)] + notes.map(NotesRow.hit) }
    }

    // MARK: - Put in order

    enum Placed: Equatable {
        case set(UUID)
        case note(UUID)
    }

    /// Edit's rows after one is dragged: a Set moves with its Notes; a Note dropped under another Set's heading moves
    /// into it. Nil where the drop changes nothing or would leave a Note above every Set.
    static func arranged(_ rows: [Placed], from: Int, to place: Int) -> [(set: UUID, notes: [UUID])]? {
        var rows = rows
        if case .set = rows[from] {
            var end = from + 1
            while end < rows.count, case .note = rows[end] {
                end += 1
            }
            var target = place
            while target < from, target > 0, case .note = rows[target] {
                target -= 1
            }
            while target > from, target < rows.count, case .note = rows[target] {
                target += 1
            }
            guard target < from || target > end else { return nil }
            let block = Array(rows[from ..< end])
            rows.removeSubrange(from ..< end)
            rows.insert(contentsOf: block, at: target > from ? target - block.count : target)
        } else {
            rows.move(fromOffsets: [from], toOffset: place)
        }
        var layout: [(set: UUID, notes: [UUID])] = []
        for row in rows {
            switch row {
            case let .set(set): layout.append((set, []))
            case let .note(note):
                guard !layout.isEmpty else { return nil }
                layout[layout.count - 1].notes.append(note)
            }
        }
        return layout
    }
}

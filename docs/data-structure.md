# Data structure

What the app stores and what the rules on it are. The exact types are in the code: the corpus repo
(`wird-project/corpus`) for the adhkār, hadith, Programs and the Qurʾān (its `QURAN-FORMAT.md`), and
`WirdKit/Sources/WirdDomain/Model`.

## Names

The code uses the screens' words. What is stored keeps its first names, because a
reader's data depends on them:

| Stored | In the code | On the screen |
|---|---|---|
| `CustomWird`, `wirdID` | `OwnCollection`; `ShippedCollection` for the corpus's | Collection |
| `EntryRow` | `Entry`; `MyWirdEntry` with its Program | an entry in My Wird |
| `pack.<id>`, `custom.<uuid>` | `ContentID`: `.shipped`, `.own` | — |
| `RecitationRow`, `recitationID` | `Sitting` | a sitting; History lists them |
| a Program with no `schedule` | `isUntimed` | «When it happens» |
| `goal` | `Goal` | the count |

## Three stores

| Store | Holds | Changes |
|---|---|---|
| `quran-<lang>.sqlite` | the Qurʾān, built by corpus from Quran Foundation's Content Sync | read-only, downloaded from `api.wird-project.com` at least every 7 days |
| `corpus-en.sqlite` | the Dhikr and Hadith corpora and the shipped Collections, a corpus release | read-only, replaced by an app update |
| the user store (SwiftData) | the reader's entries, sittings, own Collections, Notes, bookmarks and settings | the reader's; no update overwrites it |

- Corpus rows are never copied into the other stores. They are pointed at by id.
- The user store is shaped for CloudKit and runs local-only: every property optional or defaulted, never
  `@Attribute(.unique)`. It holds no sacred text except what the reader typed in a Note.
- **What the user store keeps is only ever added to**, optional or with a default: SwiftData then opens the store of any
  older build by itself, and `StoreVersionTests` opens one of builds 6 and 8. Nothing stored is renamed, retyped or
  taken out. Text a build cannot read stays in its row, is never written over, and goes to the log.
- `updatedAt` is read of the calculation settings alone. The other models keep it for syncing, to tell which of two
  phones changed a row last.
- The calculation settings would sync; the place would not.
- **A page number is never stored.** A place, a bookmark and a range are kept as an āyah, and the page is
  worked out from the edition.
- Changing language reopens the one connection. There is never a second.

## Shipped, and the reader's own

```
Collection { id, name, name_ar, description, colour, programs: [Program] }
Program    { id, name, name_ar, picture?, source?, schedule?, practices: [Practice] }
Practice   { id, selection, goal?, share?, proof: [hadith id] }
```

- Ids are opaque and permanent. Shipped ids are the same in every language file, because the user store
  points at them.
- **A shipped Collection cannot be changed.** Its Practices are not reordered or switched off.
- A Collection of the reader's own must have a name. Every Program of theirs lives in one.
- **Duplicate** makes a Program of the reader's own from a shipped one. It remembers its source and its
  Practices carry no `proof`. Entries in My Wird that pointed at the shipped one point at the copy.
- What marks a Practice prescribed is that its Collection is shipped. Its `proof` may still be empty (owner,
  2026-10-24).
- **A Program deleted on its Collection's page** is gone everywhere at once and can be had back until the page is left:
  its row keeps when it was deleted. It is deleted for good as that page is opened again, or at the next launch.
- The reader may choose a picture for any Program, shipped ones included. That choice is in the user store.

### Selection: what is said

| Kind | Points at |
|---|---|
| dhikr | one Dhikr Unit, by id |
| āyah, sūrah, juzʾ, ḥizb | one of them in the Qurʾān |
| a run of āyāt, sūrahs, juzʾ or ḥizb | the first and the last, or the first and how many |
| Note | one Note in the user store |

**A Qurʾān selection is whole āyāt at the least.** Part of an āyah said as a dhikr is a Dhikr Unit (owner,
2026-11-14): the muṣḥaf's letters, copied from the āyah's own bytes when the corpus is built, shown in the
Qurʾān's typeface, with its transliteration (owner, 2026-12-03). The reader cannot make one.

**Al-Ikhlāṣ, al-Falaq and al-Nās are three Practices** in every shipped Program that holds them (owner,
2026-12-03; [evidence](./evidence.md), Rule 1).

### Goal: the count

Three states: said once, with no counter; counted with no number to reach; a number, with or without going
past it. The second is finished from its first count. A count belongs to a Practice, never to a text.

### Share: a long Qurʾān reading in parts

```
Share { amount, unit: juzʾ | ḥizb | pages | āyāt }
```

- Only on a Qurʾān range, never beside a count, and the Practice is alone in its Program. The store refuses
  any other.
- The share is due each time the Program opens. The whole range is done once in the reset period.
- The next share starts after the last āyah the reader reached, never where the calendar says.
- A range finished early stays done until the reset. At a reset with the range unfinished the reader is
  asked: go on, or start again. Nothing is copied from the closed period.
- A share ends on the muṣḥaf's own marks; āyāt are counted from the place.

### Schedule: when it opens

```
Schedule { daily? {from, to}, weekly? {days}, monthly? {hijri_days}, yearly? {hijri_months}, resets, week_start? }
```

- The sections given must all hold. A `schedule` that opens no window fails the build.
- `from` and `to` are one of eight anchors with minutes before or after: `fajr`, `sunrise`, `dhuhr`, `asr`,
  `maghrib`, `isha`, `middle_of_night`, `last_third_of_night`. They are what adhan-swift gives; its night runs
  from Maghrib to the next Fajr.
- A day runs from Maghrib to Maghrib. Periods are Hijri.
- Hijri dates come from Umm al-Qura. A locally sighted month may begin a day either side of the calculated one, so a
  `yearly: [ramadan]` Program can open early or late against a community's start. An offline app cannot know which:
  this is a stated limitation, not a defect (Rule 6).
- `resets` says when a sitting starts over. `daily` is each time the Program opens. `weekly`, `monthly` and
  `yearly` turn at Maghrib, with the week, the Hijri month and the Hijri year. `never` is for a share alone.
- The week turns on `week_start`, the reader's day; without one, on the first of the Program's own days, or
  Sunday.

## The reader's own state

### An entry in My Wird

```
Entry { id, program, position, time? {from, to}, reminder?, share_opened }
```

- It points at a Program, shipped or their own, and never copies it. One Program may have several entries.
- **`time`** moves the Program inside the day, to any part of it, in the same anchors. The days stay the
  Program's. It is never a clock time. A Program with no `schedule` takes no time and no reminder.
- **`position`** orders the Programs with no set time. The others stand by their time.
- **A Program leaves the reader's lists by leaving My Wird.** There is no archive and no on and off.
- Removing an entry never removes its sittings.
- `share_opened` says that the share of a reading was opened and nothing of it is read yet: Today keeps it under Now.

### A reminder

```
Reminder { first?, second?, quiet, skip_if_read, words? }
```

- `first` is −60 to +60 minutes from the start. `second` is −60 to −5 from the end, never after it: a
  reminder that came only to a reader who had not finished would report a miss (never-list 11).
- It lives on the entry and nowhere else. A shipped Program carries none.
- `words` replace the Program's name on the banner, never the dhikr. There is no snooze and no badge.

### A sitting

```
Sitting { id, program, entry?, opened_at, period start and end, begun_at, ended_at?, carried_over, portion, progress }
```

- It belongs to its Program. The entry may be gone, or may never have existed. It is stored at its first act.
- `opened_at` is when its window opened, or when it was begun where there is none.
- `last_opened_at` is the same, or the last opening of a reading in shares. History is read by it, a page at a time.
- A sitting said late is kept under the day its own window began, with nothing marking it late. It may be
  said until the window next opens (owner, 2026-12-03). What is said before its window is kept as a sitting with no
  set time, which never fills the one that comes.
- A reminder belongs to the window it was set for, whenever it is answered.
- With no place known, a window is the calendar's own day, and what was said is found again once there is a place.
- One period may hold two sittings («Read Again»).
- A Program with no set time gets a sitting at the first count, and it stays open until finished, or until a
  fresh one is begun.
- `portion` is the Practices and counts as they stood, so a later edit does not rewrite the past.
- Progress is a count, whether it is done and, for a share, the āyah reached and one line for each opening. A share
  read before its window moves the place and is marked early, so that the window still has its own share to read. A line
  also keeps when it was read: its opening is when its time began.

### The rest

- **Notes**: a title and a body, in Sets. Rule 3 does not bind them. They are never shown as canonical.
- **Bookmarks** (an āyah, the date, the reader's order), recent places in the Qurʾān, recent
  searches, the phone's last known location, and the reading settings.

## The corpora

- **Qurʾān**: QCF V2, the 1421H Madinah print. The keys are the sūrah, juzʾ and āyah numbers. The āyāt carry
  their text, juzʾ, ḥizb, quarter and page; the words carry the glyphs and lines. If another edition ever
  comes, it touches the layout tables and never an āyah's identity. The āyāt a shipped Practice says as a dhikr
  carry a transliteration where Ḥiṣn's row has one (owner, 2026-12-03); the rest of the Qurʾān has none.
- **Dhikr**: a flat list of what is said. A Unit has its own Arabic, a translation and a transliteration, and
  rests on **one or more hadith or on a note**, never on both. It carries no occasion, count, order or type.
- **Hadith**: the full matn and its reference, both required, or the build fails. One matn is one Unit.

- There is no grade column. Dhikr and Hadith ids are never reused once the app is released.

How a Unit or a matn may be cut, and why no grade is kept, are the owner's rulings:
[evidence](./evidence.md) § How the texts are cut.

The corpus repo's build checks all of this and fails on a violation, and it fetches and pins the Qurʾān's sources.

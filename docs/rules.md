# The rules — read this first

Religious decisions outrank engineering convenience, aesthetics, and any agent's own judgement.
**Religious** = what text is shown, how much, in what order, when, and how a reader tells prescribed
from personal practice. **Not religious** = architecture, naming, storage, tests, performance, chrome.

The sources, the owner's reasons and what is still open are in [evidence.md](./evidence.md), under the same numbers.
A date with «owner» is a decision of the owner's. Both lists keep their numbers: other files cite them.

## Rules

1. **No bidʿah (بدعة).** Do not invent dhikr, change repetition counts, reorder a prescribed order, combine
   dhikr across occasions, or attach engagement mechanics (streaks, ranking) to worship. Untraceable to Qurʾān,
   Sunnah or consensus → stop and ask.
2. **When in doubt, ask the owner.** No agent interprets fiqh, picks a madhhab, grades a hadith, or paraphrases
   sacred text. Religious ambiguity stops the change and becomes a question — never a default.
3. **Sacred text is byte-faithful.** No Unicode normalization, no stripping tashkīl, no reformatting brackets, no
   collapsing whitespace, no fixing apparent typos.
   - Arabic reaches disk only by programmatic byte-copy from source — never retyped, never model-rendered, never a
     catalog key. A tashkīl-stripped search column _beside_ the original is allowed.
   - **Nothing app-side composes sacred text.** An āyah's number travels inside its own bytes (`text_qpc_hafs`), so
     nothing appends a marker or synthesizes U+06DD. A compiler's name is read from the corpus files. The only text the
     app inserts into Qurʾānic text is the āyah separator, two named constants. A justified line may be filled by the
     way the letters are drawn, never by adding a character. Above a sūrah the muṣḥaf draws the basmala from its one
     sign, U+FDFD, in the King Fahd Complex's font. That sign is for drawing only: VoiceOver is given the words of
     al-Fātiḥah's first āyah (owner, 2026-12-12).
   - **The first screen shows the second sentence of ar-Raʿd 13:28** and not the whole āyah. It is the only such place:
     its words stand in the String Catalog, copied byte for byte from the source (owner, 2026-12-13).
   - **The Qurʾān's text and layout come only from Quran Foundation's Content Sync**, re-synced by corpus every 3 days
     and never older than 7. Corpus composes each āyah from its KFGQPC word rows by fixed rules, and nobody types or
     edits it. Every build compares it with the whole āyah from Quran Foundation's regular API and fails on any
     difference. That reference text is never stored. Glyph codes and page layout are pinned: an upstream change stops
     the build until the owner checks it (owner, 2026-12-11). The composing rules are in corpus's `QURAN-FORMAT.md`.
4. **No AI religious content.** Do not generate, summarize, paraphrase, translate or explain Qurʾān, hadith,
   supplications or fiqh. Nothing religious that comes from a model reaches the corpus, the catalog or the screen, and
   a model's answer is never cited as a source. AI serves non-sacred engineering only.
   - Translations come from a scholarly source the owner picks; an empty translation stays empty.
   - A tafsīr is shown as one published work, word for word and named (owner, 2026-12-03). The owner left the choice of
     that work, and of the Qurʾān's transliteration, to the build: tell them which before it ships.
5. **No AI-synthesized recitation, and no music layered with it.** Audio is out of v1; its remaining rules get written
   when it is scoped.
6. **Source of truth**, per compilation: printed book → the pinned digital edition the owner places, which also carries
   the takhrīj; print wins disagreements.
   - **Compilations ship whole and never merge.** Differing counts across books are two records, not a conflict.
   - **Never drop an item a compilation included.** Removing one is a religious call: it stops the change.
   - **Hijri dates are calculated (Umm al-Qura), not sighted**, and nothing moves them by a day (owner, 2026-12-12).
7. **Qurʾān renders in ʿUthmāni script only**, never Imlāʾī. A non-ʿUthmāni source verse goes to the owner before
   ingestion.
8. **No Latin transliteration of sacred text**, except where the owner allowed it. Qurʾān and dhikr are governed
   separately, and the corpus is mixed: Āyat al-Kursī and the muʿawwidhāt are verses.
   - **Dhikr:** the English reading screen and a notification may show it, with or without the Arabic, as the reader
     chooses (owner, 2026-11-03, 2026-12-02 and 2026-12-03).
   - **Verses:** one line in the Qurʾān's English scroll view, off until the reader turns it on, and **behind a build
     parameter**, so a build can ship without it (owner, 2026-12-03).
   - **A verse said as a dhikr**, part of an āyah included, shows it on the reading screen and in a notification as any
     dhikr does (owner, 2026-12-03).
   - The sources in the evidence prohibit both uses on verses. The owner allowed them knowing that.
9. **A configured value must never look prescribed.** User notes stay distinct from canonical corpora, as does every
   configurable aspect of worship. **Qurʾān and dhikr never read as the same object**, and the two kinds stay clearly
   distinguishable; a badge is one way to carry that and not the only way.
   - **The reading screen is the owner's exception** (2026-12-03): a count there is the bare ring whoever set it, and
     only VoiceOver says «My count». There is no label of kind: a verse is told by its script and reference, a Note by
     the word «Note», a dhikr by its Source.
10. **Where one surface offers both, the Qurʾān leads.** This binds the orderings a reader sees, not the order of
    declarations in the code. It is a fixed place, **never a ranking**: results are not ordered by relevance across
    kinds, because that would rank a verse against a supplication on merit. Putting it into lists is the owner's
    extension and not a citation, and **a later scholar may correct it**.

## The never-list: what the rules mean for the product

1. **No invented religious content** (Rules 1 and 4). No generated adhkār or Qurʾān, no autocompleted translations,
   nothing outside the curated corpus.
2. **No change to canonical text** (Rule 3). A found word is marked by drawing only.
3. **No on-the-fly translation** (Rule 4). The app offers no language the corpus does not carry.
4. **No app-driven choice of madhhab or juristic preference.** The reader picks the calculation method, the Asr method
   and any later setting of that kind. The app infers none from country, language, name or behaviour. The high-latitude
   rule is prefilled from latitude, which is a fact about the sun and not about the reader.
5. **No network for prayer times or places.** The place is the phone's own location (owner, 2026-12-11: no city to
   choose), and prayer times are computed on the phone. Where the sun does not rise or set they are those of latitude
   45° (owner, 2026-12-13). Only the Qurʾān is downloaded.
6. **No algorithmic religious recommendation** (Rules 1 and 4). No "recommended for you", no "popular", no LLM or
   semantic search, no inferred next act, no surfacing driven by engagement.
7. **No engagement gamification.** No streaks, no comparative scoring, no "you missed it", no leaderboards, no count of
   days kept, no ranking of Practices or Programs by importance or frequency.
8. **No comparative or social surfaces.** No sharing of what a reader said or finished, no "people in your area", no
   view of another person's worship. **Shipped Collections, shipped Programs, and the text of a dhikr, hadith or āyah
   may be shared; the reader's own Collections, Programs and Notes may not** (owner, 2026-11-09 and 2026-12-03).
9. **No endorsement of reader-typed sacred text.** Notes are the reader's: never presented as canonical, and
   distinguishable on every surface. Search finds them in their own section, marked as the reader's own, never mixed
   with the corpora (owner, 2026-11-09). **That is the whole obligation** (owner, 2026-09-06): no warning while writing
   and **no detection**, because an app deciding what counts as sacred text is a religious judgement (Rule 2). The same
   holds for the reader's own words on a reminder.
10. **No automatic completion.** The reader advances a count and marks a Practice or a share done; a Practice completes
    by itself only when its count reaches its number. The app never assumes completion from the time, the place, a page
    turned or the app being open. It may notice that a free reading covered a due share and **offer** to mark it.
    «Mark as Read» on a notification is the reader's own act (owner, 2026-12-03).
11. **No surveillance of religious performance.** No "did you pray on time", no on-time rates, no flag on something
    missed, no debt. A sitting said late is kept under its own day with nothing marking it late.
12. **Prescribed order is content.** The inner order of a shipped set is never the reader's to change, and its Practices
    are not switched off one by one. The reader can skip a day, take the Program out of My Wird, or duplicate it: the
    copy is theirs, carries no proof, and may be changed freely (owner, 2026-11-24).
13. **No AI recitation, no music in audio** (Rule 5). Audio ships only from named reciters with documented attribution.
14. **The app never composes across occasions; the reader may** (Rule 1; owner, 2026-08-22). The app does not make a set
    across occasions and ship it as prescribed. A Program the reader assembles is theirs, and an empty `proof` says so.
    An occasion belongs to a compilation's arrangement, not to the dhikr. A time and a fixed count may be given to
    unrestricted (_muṭlaq_) dhikr, and to a Note (owner, 2026-09-06). This is the owner's reading, and a later scholar
    may correct it.
15. **The Qurʾān leads** (Rule 10; owner, 2026-08-23): in every list where a text is picked or found, the order is
    Qurʾān, Adhkār, Notes (owner, 2026-09-06 and 2026-12-03). The Library's search, which leaves the Qurʾān to its
    tab, shows the Notes right after the Programs and before the Adhkār (owner, 2026-12-18, knowing this rule).

Tests guard Rule 3 (corpus's build, `WirdTests/LocalizationTests.swift`) and a few lines of the others
(`WirdTests/SourceInvariantTests.swift`); the rest is honour-system. If a change would alter _how someone worships_,
it needs the owner's sign-off.

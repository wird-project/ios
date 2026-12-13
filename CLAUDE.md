# Wird

**Wird** (وِرْد, a fixed personal portion of devotional reading) is an iPhone app for adhkār, supplications and reading
the Qurʾān from the muṣḥaf. Everything it shows comes from authenticated sources.

iPhone only · iOS 27 · Swift 6, `MainActor` by default · SwiftUI · SwiftData · GRDB · Swift Testing

## Islamic compliance

@docs/rules.md

**Stop and ask the owner** before a change that touches sacred text, a count, an order, an occasion, or how someone
worships. Bring the question with its sources (the `shamela` MCP server has the books).
Check the never-list, the second half of the rules, before adding a feature. The sources and the owner's reasons are in
[`docs/evidence.md`](docs/evidence.md): open it for a religious question.

## Where things are

| Path | What |
|---|---|
| `Wird/App/` | `WirdApp`, the launch (`AppLaunch`), `RootView`, and `AppModels`, which makes each model once and puts them in the environment |
| `Wird/Services/` | The corpus as it is read now and the Qurʾān's download (`Corpus`), the phone's place and the times that follow from it, the one way a Program is opened and what is said in it kept (`Openings`), the log, `Search/`, `Reminders/` |
| `Wird/Debug/` | The debug sheet, what previews stand in (`SampleApp.swift`), and launch arguments for tests (`UITestLaunch.swift`) |
| `Wird/Features/` | One folder a screen area: `FirstOpen`, `MyWird` (Today), `Library`, `Quran`, `Reading` (the one reader), `Search`, `Notes`, `Settings` |
| `Wird/Design/`, `Wird/Shared/` | Faces, sizes and settings; parts used in more than one place, those of both readers in `Shared/Reader/`. Look here before making one |
| `Wird/Resources/` | Pictures, String Catalogs, the corpus, licenses, property lists, entitlements |
| `WirdKit/` | `WirdDomain` (model, schedule), `WirdData` (the corpus, GRDB), `WirdStore` (what the reader keeps, SwiftData: six stores over one `UserDatabase`), `WirdUI` (what the app and the notification both draw) |
| `WirdNotification/` | A reminder held open |
| `Config/` | The build's settings, one `.xcconfig` a target and a configuration; none stands in the project |
| `scripts/` | The app's scripts (Bun). Every new script goes here |
| `docs/data-structure.md` | What is stored and its rules |
| [`DESIGN.md`](DESIGN.md) | Sizes and looks |
| [`corpus`](https://github.com/wird-project/corpus), [`site`](https://github.com/wird-project/site) | Repos of their own: the adhkār and Qurʾān data; the website and the download API |
| `CLAUDE.local.md`, not in git | Where the owner's Mac keeps what is private: the design, the other repos' clones, App Store Connect |

## How we work

1. **Plan** a new feature or a change across many files, and wait for a yes. Build small changes directly. No plan,
   spec or status file goes in the repo: decisions live in the code and the commit message.
2. **Load the skill** for the work (below), then build.
3. **Test** what the change could break, and look at it running.
4. **Review** with `ponytail:ponytail-review` when the code's behaviour changed, and fix what it finds.
5. **Show** the owner a change that can be seen, and commit on a yes. Commit anything else once its tests pass.

Other sessions share this folder: stage your own files by path, never `git add -A`, and make no worktree.

## Skills

**Load the skill before writing or reviewing code in its area**, once a session. Not for a word or a single value.
This file and `DESIGN.md` win over a skill.

| Work | Skill |
|---|---|
| Any view: its look, states, layout | `match-figma` |
| VoiceOver, Voice Control, focus, text sizes | `ios-engineering-skills:ios-accessibility` |
| Stacks, sheets, bars, links | `swiftui-skills:swiftui-navigation` |
| Drags, holds, taps that compete | `swiftui-skills:swiftui-gestures` |
| Movement and transitions | `swiftui-skills:swiftui-animation` |
| A UIKit view or recognizer | `swiftui-skills:swiftui-uikit-interop` |
| Slow or flickering screens | `swiftui-skills:swiftui-performance` |
| `async`, actors, isolation warnings | `swift-core-skills:swift-concurrency` |
| Tests | `swift-core-skills:swift-testing` |
| An upload, only when the owner asks | `testflight` |

Before building or fixing system UI, read what Apple recommends through the `sosumi` MCP server.

## Design

- **Who wins:** the owner; then Figma's layers for the look and `DESIGN.md` for the sizes; then the design's
  handoff, whose `README.md` gives its own order.
- **Words** come from the design's copy, into the String Catalog by a one-off script that leaves the rest of the file as
  it is. Frames hold samples of sacred text: this repo's sources are right.
- **The Figma file, the handoff and the copy are private.** Where `CLAUDE.local.md` names none, work from `DESIGN.md` and
  the screens that are built, and ask for a frame or a word in an issue.
- A size or look that changes on a built screen changes in `DESIGN.md` in the same commit.
- Figma is only for looking, through `figma-console`. If «Wird» is not connected, ask the owner.

## Code

- The simplest thing that works: what iOS gives, then what the repo has, then our own.
- Doc comments, no commentary. A `///` summary stands on every public declaration of WirdKit, and on any other type or
  function whose name does not make its purpose plain. A `//` only gives a reason the code cannot show. Remove the rest
  in a file you edit. `TODO`, `FIXME`, `shortcut:` and tool directives stay.
- A comment gives its reason in words, without an owner's date or a design code (`S53`, `D934`). A religious reason cites
  its rule in `docs/rules.md`.
- A view shows state and holds its own with `@State`. Rules live outside views, in types a test can make.
- A view takes from the environment the one `@Observable` model it needs. A new model is made in `AppModels` and
  handed on by its `.models(_:)`.
- GRDB stays inside `WirdData`, SwiftData models inside `WirdStore`, every property optional or defaulted (CloudKit).
- Testers have data on their phones: a stored model only gains what is optional or has a default, and a test opens the
  stores of older builds. Any other change needs a migration from each of them.
- Strings live in the String Catalogs, English and Arabic, plurals as variations. Corpus text is never one, but for the first screen's half verse (Rule 3).
- Numbers and dates follow `@Environment(\.locale)`.
- Edit code with Edit or Write, so the change shows as a diff; scripts are for catalogs, byte copies and wide
  mechanical changes.

**Do not**
- add a view-model layer, or `@Attribute(.unique)`
- type or generate sacred Arabic: copy its bytes
- run `xcodebuild -exportLocalizations`: it drops entries
- override `SWIFT_DEFAULT_ACTOR_ISOLATION` on the command line: it breaks GRDB
- subset, convert or re-pin a muṣḥaf font before the owner has compared how it draws

## Build and test

XcodeBuildMCP with its session defaults, on the simulator `Wird`; where there is none yet, `xcrun simctl create Wird "iPhone 17"`.
`Wird SE` is for small-screen checks and `Wird 2` for when `Wird` is taken: run those with `xcodebuild`, their own
`-destination id=…` and `-derivedDataPath`, and leave the defaults alone. When the owner's iPhone is connected, offer
`build_run_device`. The ID of a simulator or an iPhone never goes in a file.

| When | Run |
|---|---|
| While working, and before a commit | `test_sim` with `extraArgs: ["-only-testing:WirdTests"]` |
| Before every commit | `scripts/check`: format, lint, secrets, with the tools of `mise.toml`. No warning of SwiftLint passes: correct the code, never the rule |
| `WirdKit` changed | `swift_package_test` on `WirdKit` |
| A text of the app is new or changed, after a build | `bun scripts/strings.ts <the build's derived data folder>`: is it in the catalog? |
| A screen changed, before the commit | its class in `WirdUITests`, the same way |
| Before an upload | everything |

- `boot_sim` first and leave it booted («current state: Booted» is fine). If another session is testing the same code,
  wait and use its result.
- Zero tests passed is a failure, even when the run says SUCCEEDED.
- A test that reads the Qurʾān carries `.needsQuran`, or `needsQuran()` in `WirdUITests`: a clone without it skips them.
- A crash in an unrelated test after a `WirdKit` model change is stale objects: `swift_package_clean`.
- VoiceOver checks are Claude's: batch them in one run, and wait for the event with a timeout.

| Data the build needs | Refresh |
|---|---|
| Qurʾān, `quran/`: Debug and tests only, at most 7 days old; Release downloads it | In corpus: `bun src/cli.ts quran --store <this repo>` (`README.md`) |
| Muṣḥaf fonts, `fonts/`, pinned in `scripts/font-pins.json` | `bun scripts/fonts.ts` |
| Adhkār, hadith, Programs, `Wird/Resources/Corpus/corpus-en.sqlite`, not in git, pinned in `scripts/corpus-pin.json`: the build stops at any other | `bun scripts/corpus.ts` |

When `wird-project/corpus` has a newer release than `scripts/corpus-pin.json` names, tell the owner and offer to update the pin.

New data leaving the phone, or an API Apple wants a reason for, changes `Wird/Resources/PrivacyInfo.xcprivacy` in the same commit.

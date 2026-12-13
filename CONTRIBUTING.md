# Contributing

Thank you for helping. Wird shows sacred text and is used in worship, so some things here are stricter than in other apps.

## The religious rules come first

Read [`docs/rules.md`](docs/rules.md) before anything else. In short:

- **Never type, correct or generate sacred Arabic.** It comes from its source byte for byte, by script.
- **Nothing religious comes from an AI model**: no text, translation, summary or explanation.
- **Do not change a text, a count, an order or an occasion**, or anything else about how someone worships. Open an issue
  with your sources instead. The owner of the app decides, and until then the change waits.
- **No streaks, scores, rankings or recommendations.** The second half of the rules lists what the app will never have.

A mistake in a dhikr, a hadith or a translation is corrected in
[`wird-project/corpus`](https://github.com/wird-project/corpus), where those texts live. A mistake in the Qurʾān's text:
open an issue here.

## Before you start

- A small fix can come as a pull request right away.
- For a new feature or a change to a screen, open an issue first. The design is not public, so ask for what you need.

## Setting up

Follow [«Run it»](README.md#run-it) in the README. You can work without the Qurʾān: the tests that need it are skipped.

## Code

- Use what iOS gives, then what the repo already has, then write your own.
- Views hold their own state. Rules live outside views, where a test can reach them.
- Sizes, colours and movement are in [`DESIGN.md`](DESIGN.md), and what is stored is in
  [`docs/data-structure.md`](docs/data-structure.md). A change to either goes in the same commit.
- People have data on their phones: a stored model only gains properties that are optional or have a default.
- Every text the app shows is in `Wird/Resources/Localizable.xcstrings`, in English and Arabic. Edit it in Xcode. If you
  do not write Arabic, say so in the pull request: one test fails until a person has written it. Never use Xcode's Export Localizations, which
  drops entries.
- A comment gives a reason the code cannot show.

[`CLAUDE.md`](CLAUDE.md) has the same in more detail. It is written for the AI agent that works on the app.

**If you use Claude Code,** the repo brings its settings. Once you trust the folder, it formats each Swift file it edits,
and it asks before it starts a server of `.mcp.json`: XcodeBuildMCP, which needs Node, for builds and tests, Apple's
documentation, and a library of Islamic books, which may ask you to log in. The plugins that `CLAUDE.md` names you install
yourself, each with `claude plugin install <its line in enabledPlugins of .claude/settings.json>`. The design's files that
some skills name are not public.

## Checks

Before you open a pull request:

1. `scripts/check` looks at the format, the lint and secrets, and no warning passes.
2. Run the tests of the scheme `Wird` in Xcode, on an iPhone simulator, and `swift test` in `WirdKit` if you changed it.
   Nothing runs on GitHub, so say in the pull request what you ran.
3. After a new or changed text, `mise exec -- bun scripts/strings.ts <the build's derived data folder>` says whether the
   String Catalog has it.
4. For a change that can be seen, add a screenshot in the light and the dark, in both languages, and look at it at the
   largest text size.

## License

Your contribution is under the [MIT License](LICENSE), as the rest of the code is.

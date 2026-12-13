# Wird

**Wird** (وِرْد, a fixed personal portion of devotional reading) is an iPhone app for saying one's adhkār and reading the
Qurʾān. It opens on what belongs to this time of the day: the morning's adhkār until Dhuhr, those after a prayer once
that prayer begins. Everything it shows comes from a named source. It has no account, no ads and no tracking, and it
counts no streaks.

<p>
  <img src="docs/pictures/today-en-light.jpg" width="30%" alt="Today: the morning's adhkār on a card, and the later ones under it by prayer">
  <img src="docs/pictures/read-lines-en.jpg" width="30%" alt="Reading: one dhikr in Arabic, English and transliteration, with its count">
  <img src="docs/pictures/today-ar-dark.jpg" width="30%" alt="Today in Arabic, in the dark">
</p>

It is in English and Arabic, for iPhone with iOS 27. More at [wird-project.com](https://wird-project.com).

## Run it

1. Install Xcode 27.2 and [mise](https://mise.jdx.dev), which brings the other tools at the versions in `mise.toml`.
2. In the repo, run:

   ```sh
   mise install
   mise exec -- bun scripts/fonts.ts    # downloads the muṣḥaf's fonts into fonts/, about 100 MB
   mise exec -- bun scripts/corpus.ts   # downloads the adhkār, the hadith and the Programs, about 1 MB
   ```

3. Open `Wird.xcodeproj` and run the scheme `Wird` on an iPhone simulator.

The build warns that the Qurʾān is missing. The app runs without it.

**On your own iPhone**, put your team and an identifier of your own in `Config/Local.xcconfig`, which git ignores:

```
WIRD_TEAM = <your team's id>
WIRD_BUNDLE_ID = com.example.wird
```

### The Qurʾān

Its text is not in this repo, because the terms of [Quran Foundation](https://quran.foundation), which provides it, forbid
that. Without it the app has no sūrahs, the verses among the adhkār say that they did not open, and the tests that read
them are skipped.

To have it in your builds, make a Backend/server app with the Client Credentials grant in Quran Foundation's
[Developer Console](https://dev-console.quran.foundation/projects/new): it gives you a client id and secret at once, and
Content Sync is included. Then, in a clone of [`corpus`](https://github.com/wird-project/corpus) with the production pair in
`QF_CLIENT_ID` and `QF_CLIENT_SECRET`, run `bun install` and `bun src/cli.ts quran --store <the path of this repo>`.

A copy may live 7 days, and after that the build stops until you run the last command again. A Release build never has a
copy in it: that app downloads the Qurʾān when it is first opened.

## How it is built

Swift 6 and SwiftUI. SwiftData keeps what the reader makes, and GRDB reads the adhkār and the Qurʾān from SQLite. Prayer
times are computed on the phone with [Adhan](https://github.com/batoulapps/adhan-swift).

| Folder | What is in it |
|---|---|
| [`Wird/`](Wird/) | The app: its screens in `Features/`, what they share in `Design/` and `Shared/`, the rest in `App/` and `Services/` |
| [`WirdKit/`](WirdKit/) | A Swift package: the model and the schedule, the corpus, what the reader keeps |
| [`WirdNotification/`](WirdNotification/) | A reminder held open |
| [`Config/`](Config/) | The build's settings: Debug, TestFlight for testers, Release for the App Store |
| [`scripts/`](scripts/) | The app's scripts, in Bun |
| [`docs/`](docs/) | The religious rules, the evidence behind them, what is stored |
| [`DESIGN.md`](DESIGN.md) | Sizes, colours, movement |

The adhkār, the hadith and the Programs come from a release of [`corpus`](https://github.com/wird-project/corpus), which
`scripts/corpus-pin.json` names. The build stops if another one is there. The website and the service that sends the app
its Qurʾān are in [`site`](https://github.com/wird-project/site).

## Contributing

What is shown, how often it is said and in what order is decided by [the rules](docs/rules.md), and never by what is
easier to build. Read them first, then [`CONTRIBUTING.md`](CONTRIBUTING.md). A security problem goes
[here](SECURITY.md).

## License

- **The code** is under the [MIT License](LICENSE).
- **The Wird name, its mark, its icon and its pictures** are not: all rights reserved. That is
  `Wird/Resources/AppIcon.icon`, the pictures in `Wird/Resources/Assets.xcassets` and those in `docs/pictures`.
- **The frame around a sūrah's name** (`Wird/Design/SurahFrame.json`) is the King Fahd Complex's, traced by
  [quran-ws](https://github.com/quran-ws/quran-assets). The Complex allows its reuse for anything but printing.
- **The adhkār data** is not in the repo. It is CC0 1.0, from [`corpus`](https://github.com/wird-project/corpus).
- **The fonts** are not in the repo and keep their own terms. `scripts/fonts.ts` downloads the muṣḥaf's 604 page fonts from
  [quran.com](https://quran.com) and four others from [QUL](https://qul.tarteel.ai), which marks the licence of some of its
  fonts as not yet confirmed.
- **The Qurʾān** is not in the repo either, but for the second sentence of 13:28 on the first screen, in Arabic and in
  Saheeh International's translation.

---
version: alpha
name: Wird
description: >-
  An iPhone app for the adhkār and the Qurʾān. Apple draws the app; Wird adds one accent, the Programs' pictures,
  the books' covers, one ring, and lines tall enough for vowelled Arabic. A token here is Wird's own. Anything
  without a token is the system's, taken by its name and never by a copied value. 1px is 1pt at the default text size.

colors:
  primary: "#856D46"
  on-primary: "#FFFFFF"
  primary-dark: "#C2A777"
  on-primary-dark: "#000000"
  primary-increased-contrast: "#665335"
  primary-dark-increased-contrast: "#D8C4A0"
  readable-grey: "#6E6E73"
  picture-text: "#FFFFFF"
  picture-text-small: "rgba(255, 255, 255, 0.85)"
  card-text-small: "rgba(255, 255, 255, 0.7)"
  picture-text-past: "rgba(255, 255, 255, 0.25)"
  picture-text-next: "rgba(255, 255, 255, 0.17)"
  picture-hairline: "rgba(255, 255, 255, 0.20)"
  picture-wash: "rgba(0, 0, 0, 0.32)"
  picture-wash-mushaf: "rgba(0, 0, 0, 0.30)"
  card-wash: "rgba(0, 0, 0, 0.35)"
  card-fade-middle: "rgba(0, 0, 0, 0.60)"
  card-fade-foot: "rgba(0, 0, 0, 0.76)"
  cover-rosewood: "#80514C"
  cover-henna: "#96401A"
  cover-saffron: "#855400"
  cover-leather: "#47362A"
  cover-leather-top: "#6A4714"
  cover-olive: "#415A1E"
  cover-emerald: "#00615F"
  cover-ink: "#34495E"
  cover-indigo: "#1C3A6B"
  cover-violet: "#5A2A73"
  cover-pomegranate: "#7A1F35"
  cover-parchment: "#F6EFE2"
  cover-parchment-foot: "#EADFCB"

typography:
  practice:
    fontFamily: SF Pro
    fontSize: 28px
    fontWeight: 600
    lineHeight: 34px
  practice-arabic:
    fontFamily: SF Arabic
    fontSize: 28px
    fontWeight: 600
    lineHeight: 1.6
  practice-beside:
    fontFamily: SF Pro
    fontSize: 22.4px
    fontWeight: 600
    lineHeight: 27.2px
  practice-beside-arabic:
    fontFamily: SF Arabic
    fontSize: 22.4px
    fontWeight: 600
    lineHeight: 1.6

rounded:
  cover-spine: 2px
  cover-edge: 6px
  picture: 8px
  chip: 10px
  tile: 12px
  card: 16px
  card-large: 20px
  rows: 26px
  picture-box: 32px
  capsule: 9999px

spacing:
  "2": 2px
  "4": 4px
  "6": 6px
  "8": 8px
  "10": 10px
  "12": 12px
  "14": 14px
  "16": 16px
  "20": 20px
  "24": 24px
  "28": 28px
  margin: 16px

components:
  button-main:
    backgroundColor: "{colors.primary}"
    textColor: "{colors.on-primary}"
    rounded: "{rounded.capsule}"
  button-main-dark:
    backgroundColor: "{colors.primary-dark}"
    textColor: "{colors.on-primary-dark}"
    rounded: "{rounded.capsule}"
  button-main-increased-contrast:
    backgroundColor: "{colors.primary-increased-contrast}"
    textColor: "{colors.on-primary}"
  button-main-dark-increased-contrast:
    backgroundColor: "{colors.primary-dark-increased-contrast}"
    textColor: "{colors.on-primary-dark}"
  small-read-text:
    textColor: "{colors.readable-grey}"
  card-large:
    textColor: "{colors.picture-text}"
    rounded: "{rounded.card-large}"
    padding: "{spacing.14}"
    width: 246px
    height: 328px
  card-large-fade-middle:
    backgroundColor: "{colors.card-fade-middle}"
  card-large-fade-foot:
    backgroundColor: "{colors.card-fade-foot}"
  card-wide:
    textColor: "{colors.picture-text}"
    rounded: "{rounded.card}"
    padding: "{spacing.8}"
    height: 72px
  card-wide-picture:
    rounded: "{rounded.picture}"
    size: 56px
  card-wide-picture-edge:
    backgroundColor: "{colors.picture-hairline}"
    size: 1px
  chip:
    textColor: "{colors.picture-text}"
    rounded: "{rounded.chip}"
    padding: "{spacing.12}"
    height: 56px
  program-row-picture:
    rounded: "{rounded.picture}"
    size: 48px
  picture-box:
    textColor: "{colors.picture-text}"
    rounded: "{rounded.picture-box}"
    padding: "{spacing.16}"
  reading-ground:
    backgroundColor: "{colors.picture-wash}"
  mushaf-ground:
    backgroundColor: "{colors.picture-wash-mushaf}"
  practice-now:
    textColor: "{colors.picture-text}"
    typography: "{typography.practice}"
  practice-now-arabic:
    textColor: "{colors.picture-text}"
    typography: "{typography.practice-arabic}"
  practice-past:
    textColor: "{colors.picture-text-past}"
    typography: "{typography.practice-beside}"
  practice-next:
    textColor: "{colors.picture-text-next}"
    typography: "{typography.practice-beside}"
  practice-past-arabic:
    textColor: "{colors.picture-text-past}"
    typography: "{typography.practice-beside-arabic}"
  practice-next-arabic:
    textColor: "{colors.picture-text-next}"
    typography: "{typography.practice-beside-arabic}"
  practice-line:
    textColor: "{colors.picture-text-small}"
  progress-line:
    rounded: "{rounded.capsule}"
    width: 96px
    height: 4px
  cover:
    rounded: "{rounded.cover-edge}"
    width: 115px
    height: 172px
  cover-row:
    rounded: "{rounded.cover-edge}"
    width: 30px
    height: 45px
  cover-rosewood:
    backgroundColor: "{colors.cover-rosewood}"
    textColor: "{colors.picture-text}"
  cover-henna:
    backgroundColor: "{colors.cover-henna}"
    textColor: "{colors.picture-text}"
  cover-saffron:
    backgroundColor: "{colors.cover-saffron}"
    textColor: "{colors.picture-text}"
  cover-leather:
    backgroundColor: "{colors.cover-leather}"
    textColor: "{colors.picture-text}"
  cover-leather-top:
    backgroundColor: "{colors.cover-leather-top}"
    textColor: "{colors.picture-text}"
  cover-olive:
    backgroundColor: "{colors.cover-olive}"
    textColor: "{colors.picture-text}"
  cover-emerald:
    backgroundColor: "{colors.cover-emerald}"
    textColor: "{colors.picture-text}"
  cover-ink:
    backgroundColor: "{colors.cover-ink}"
    textColor: "{colors.picture-text}"
  cover-indigo:
    backgroundColor: "{colors.cover-indigo}"
    textColor: "{colors.picture-text}"
  cover-violet:
    backgroundColor: "{colors.cover-violet}"
    textColor: "{colors.picture-text}"
  cover-pomegranate:
    backgroundColor: "{colors.cover-pomegranate}"
    textColor: "{colors.picture-text}"
  cover-parchment:
    backgroundColor: "{colors.cover-parchment}"
    textColor: "{colors.cover-leather}"
  cover-parchment-foot:
    backgroundColor: "{colors.cover-parchment-foot}"
    textColor: "{colors.cover-leather}"
---

# Wird

## Overview

Wird is a quiet place to say one's adhkār and read the Qurʾān. It should feel like an app that came with the phone:
plain pages, Apple's own parts, and nothing that asks for attention. The colour comes from the pictures. Each Program
has a window, an arch open on a view, and while its words are being said that view becomes a soft dark ground and the
words are the brightest thing on the screen.

**Apple draws the app, and Wird draws a few things on it.** To choose any value, take the first that applies:

1. **Apple has a name for it** (a text style, a semantic colour, a material, a shape, a control): use the name and
   write no number. Dark mode, Increase Contrast, Reduce Transparency and the text size then follow by themselves.
2. **Apple publishes a number:** use it. A touch area of 44, text contrast of 4.5:1 (3:1 from 18pt or in bold), about
   12 around a button with a shape and 24 around one without.
3. **Neither:** use a token from this file. If none fits, take the nearest step and do not add one.

**The owner** of the app decides how it looks. A line marked (owner) is such a decision and wins over everything else,
Apple's advice included. The design itself is a Figma file that is not public. Where it and this file differ, the file
in Figma has the look (ground, blur, colour, opacity, text style, order, states) and this one the sizes (corners, gaps,
paddings, widths, heights). When a built screen shows that a value is wrong, change it here in the same commit.

The owner has chosen these knowing that Apple advises otherwise. Do not "correct" them:

- the Practices already said and still to come, dimmed below the contrast floor;
- a picture behind the reading screen;
- the ring going clockwise in Arabic;
- the owner's calligraphy as the Qurʾān tab's symbol;
- the short wait after a Practice's last count.

## Colors

### Apple's

| For | SwiftUI or UIKit |
|---|---|
| A plain page | `Color(.systemBackground)` |
| A page of boxes, and its boxes | `Color(.systemGroupedBackground)`, `Color(.secondarySystemGroupedBackground)`: a `Form` or a `List` brings both |
| A name, a text, a title, a bar's buttons | `.primary` |
| A second line, a footnote | `.secondary`; `Color(.secondaryLabel)` in a `List`, where `.secondary` is another grey and stays pale under Increase Contrast |
| A field's placeholder | `Color(.placeholderText)`; a search field's is Apple's own |
| A chevron | `.tertiary`; `.secondary` in Edit My Wird and Time and Reminder, where an open row's is in the accent |
| A field's ground | `Color(.tertiarySystemFill)` |
| A line between rows | `.separator` |
| Removing, on the act itself and nowhere else | `role: .destructive` |

### The accent

`primary` is Pale dune (owner), darker in the light and paler in the dark. The asset `AccentColor` holds its four
values, so write `.tint` or `Color.accentColor`, never a hex.

- **It marks** the main button, a text button on a page, a switch that is on, the chosen tab, "more", a found word and
  the sign of a chosen thing. At 12 % it is the ground of a capsule of words or of a leading symbol.
- **It never marks** the ring, the progress line or a bar's buttons, but Done where it keeps changes, and the arc of a
  ring while it is held.
- **Words on it** are white in the light and black in the dark. White on the dark accent cannot be
  read, so look at every main button in the dark.

`readable-grey` is for small grey text that must be read, such as a page number: only in the light, on white or on the
grouped background. In the dark use `.secondary`, and under Increase Contrast `.primary` (`readableSecondary` is all
three).

### Over a picture

A card, a chip and the reading screen are in the dark scheme whatever the phone is in, so `.primary`, `.secondary` and
`.tint` give the right values there: `.environment(\.colorScheme, .dark)`.

- A card's second line is `card-text-small`, and white under Increase Contrast.
- On the reading screen the small line under the words is `picture-text-small`. On the plain page it is
  `readable-grey` in the light and `picture-text-small` in the dark, and under Increase Contrast `.primary`
  (`readingTextSmall` is all three).
- `picture-wash` lies over the blurred picture, the same from top to foot. A tile that shows a picture to choose has
  `picture-wash-mushaf` on top of that.
- A large card's words stand on a fade from its foot: clear, then `card-fade-middle`, then `card-fade-foot`.

### The colours of a page

Slate, Linen, Sand and Ivory, each with its values for the light and the dark in `PageColour.swift`. All that stands on
the page comes from the colour of its words: 85 % for a small line, 65 % for what the muṣḥaf shows as read, 25 % for a
track and a separator. The bar's and the sheet's buttons keep Apple's colours. Increase Contrast takes the words to
black or white.

### A Collection's cover

Eleven colours, in the order of the tokens, the same in the dark. A new Collection starts on the first that the
reader's others do not use. Leather and Parchment run between their two values from top to foot.

## Typography

**Latin** is SF Pro and **Arabic** is SF Arabic, both from the system font. Use Apple's text styles
(`.font(.headline)`), never a fixed size.

| For | Style |
|---|---|
| A page's title | Large Title, Bold |
| A section's title | Title 2, Bold; a small section's, Headline |
| A row's name, its second line | Body, Subheadline |
| A card's name, its second line | Headline, Footnote |
| A capsule on a card | Caption, Semibold |
| The name in the reading screen's bar, the place under it | Subheadline, Semibold, and Headline where it is one Practice; Caption (owner) |
| A row's number in Contents | Subheadline (owner) |
| The line under a group | Footnote |
| The words being said | `practice`: Title, Semibold |
| The Practices before and after, in Lines | `practice-beside`: the same text drawn at 80 % |
| The words in Scroll | Title 2, Regular |
| In English, the Arabic over its translation | 70 % of the words being said, Regular; the muṣḥaf's face 85 %. The same in Scroll |
| In English, the transliteration under it | 55 % of them, never under 11, Regular, in the count line's colour |

- **Line height.** Latin keeps Apple's. A Practice in Arabic takes `.lineHeight(.multiple(factor: 1.6))`, so that no
  vowel mark touches the line above. For Arabic in the other styles start from the system's. Where marks touch, these
  heights are enough at the default size: Large Title 45, Title 36, Title 2 29, Title 3 27, Headline 24, Body 22,
  Subheadline 20, Footnote 18, Caption 17.
- **The three lines in English** keep that proportion at every text size, with 12 between them in Lines and 20 at the
  largest (owner).
- **The Qurʾān** has its own faces, already in the app (`MushafFace`, `QuranFace`), and they are never replaced, made
  bold or mixed with SF Arabic. Change nothing about how they are drawn without the owner.
- **Every text grows** with the phone's text size, to the largest, but a bar's title, which Apple stops itself. Only
  reading text has its own size (`readingTextSize()`).
- **Nothing ends in "…".** Text wraps. Where it must be cut, its last line fades out over 96, and over 28 in the reading
  screen's bar and foot. The fade is at the end of the words' own direction, so an Arabic line in the English app keeps
  its first words. The Qurʾān is never cut inside a line.

## Layout

- **The side margin is 16 on every screen.** Bars, safe areas, rows, sheets and menus keep Apple's own metrics.
- Between the things we draw, use the scale and nothing between its steps:

| Step | For |
|---|---|
| 2 | The lines of one block |
| 4 | Words under a picture; above and below a Practice |
| 6 | A symbol and its word; under a section's heading |
| 8 | Inside a wide card; small cards side by side; a text and the line under it |
| 10 | My Wird's cards, side by side and one under the other |
| 12 | Buttons side by side; the first section under a title |
| 14 | Inside a large card |
| 16 | The margin; inside the end box |
| 20 | Between rows of covers |
| 24 | Between Practices |
| 28 | Above a section |

- **A height is a minimum.** Write `minHeight`, so that larger text can grow the part.
- **Large text changes the layout.** From the first accessibility size a value goes under its label, a row loses its
  picture, and cards take the column's width. A wide card loses its picture from the fourth. Take out an element that
  says nothing new before the text has to shrink. Our own signs grow with the text to about twice their size.

## Elevation & Depth

Depth comes from Apple's two kinds of material, each in its own place.

| Layer | Material |
|---|---|
| Bars, the tab bar, sheets, menus, buttons that float | Liquid Glass, which the system's parts bring by themselves. Never tinted, never drawn by us |
| The ground of a wide card and of a chip | None: the view in the Program's window, blurred beforehand for that part (`ground-*`, `chip-*`) and filling it with 48 more on every side, under `card-wash`, so its colour shows. Before Sleep's is the water beside the moon's reflection, not the middle of the view (owner) |
| The capsule on a large card | None: the strip of the card's own picture behind it, blurred beforehand (`capsule-*`), under `picture-wash`, so the window shows through it. A material turns it flat grey (owner) |
| The box at a reading's end and the one on a Program's page, over a picture | Black at 40 %, in the phone's light and dark alike, with no line at its edge (owner) |
| A box over a picture in the first open | The step's own picture again, blurred by 30 and darkened, as it stands behind the box |
| The reading screen | None: the picture is blurred beforehand and nothing blurs live |

- **No glass in the content,** and none behind sacred text.
- A material answers Reduce Transparency and Increase Contrast by itself. Do not imitate one with a black layer and a
  blur, and do not write a fallback colour for it. The boxes and the capsule over a picture, above, are the exceptions:
  under either setting the end box, a Program page's box and the capsule are `Color(.secondarySystemBackground)`.
- **No shadow of ours,** except the soft one drawn under a book's cover.
- No blur or dimming of ours behind a menu or under a bar.

### The parts of a window's picture

Every blur is made once, beforehand, with ImageMagick and by hand, since a new window is rare. From the picture and from
its view, the crop that shows only what is seen through the arch, 240 on its longer side:

| Asset | Made from | Size | Gaussian blur (sigma) |
|---|---|---|---|
| `window-*` | The picture | 1040 × 1392 | None |
| `cover-*` | The square at the picture's top | 168 × 168 | None |
| `capsule-*` | The picture at 492 wide, the strip 28 from its top | 492 × 44 | 20.8 |
| `ground-*` | The view | As the view | 12 |
| `chip-*` | The view | As the view | 20 |
| `reading-*` | The view, filling 201 × 437, its middle kept | 101 × 219 | 23.9 |
| `solid-*` | The mean colour of `reading-*` | A colour | |

`PhotoParts.swift` does much the same in the app for a photo of the reader's own.

## Shapes

- **Capsule** for buttons, the search field and words in a chip of their own. On a card that can wrap at large text,
  the capsule becomes a rounded rectangle with the `tile` corner.
- **Concentric** for a shape near the corner of another: the inner corner is the outer one less the gap between them.
  Give the outer view `.containerShape(_:)` and the inner one `ConcentricRectangle`. A wide card is 16 with a gap of
  8, so its picture is 8. The end box is 32 with a gap of 16, so the card in it is 16.
- **Fixed** for the rest. `Corner.swift` has them by name:

| Corner | For |
|---|---|
| `picture` 8 | A small picture; a field in a row |
| `chip` 10 | A chip of My Wird |
| `tile` 12 | A ground's tile; a picture to choose; a text button that can run to many lines; the capsule on a large card |
| `card` 16 | A wide card; a box of rows the app draws itself; the picture at the head of a Program's page |
| `card-large` 20 | A large card |
| `rows` 26 | A frosted box of rows over a picture, in the first open |
| `picture-box` 32 | A box over a picture |

- **A box of rows on a plain page has no corner of ours.** It is a `List` with `.insetGrouped` or a
  `Form`, and its corner is the system's. Today is the exception: a `List` lifts a whole row on a touch and hold, not the
  card under the finger, so that page scrolls and draws its boxes with the `card` corner.
- **A book's cover** is a drawing: `cover-spine` at the spine and `cover-edge` on the outer side.

## Components

Only what Wird draws is here. A bar, list, switch, menu, sheet, alert, stepper, segmented control or search field is
Apple's, and so are the pressed, focused and disabled looks.

### Cards, rows and books

- **Main button.** `.borderedProminent` in a capsule, `.controlSize(.large)`, the full width where it stands alone.
  One on a screen. Its label is `systemBackground`: white on the light mode's gold, black on the dark mode's. While it
  cannot be used it is `.disabled(true)`, with no colours of ours.
- **Making and changing a Program.** The tab bar is away on every page of it, and × and ✓ are the only ways out
  (owner). ✓ is grey until there is something to save.
- **Large card.** The Program's window fills it. The occurrence is in a capsule at the top with the ring across from
  it, and the name and second line are on the fade at the foot. Once said, the capsule says so and the ring is a
  filled tick.
- **Wide card.** The picture, the name over its second line, and the ring at the end. The picture has a hairline
  inside its edge (`picture-hairline`).
- **Chip.** The name alone, in Headline, on one line or two. No picture, no ring.
- **Program row.** An Apple list row with a picture of 48. In Add Program it ends with a switch: on means in My Wird.
- **Add Program.** A Program row in a box of its own (`Color(.secondarySystemBackground)`, the `card` corner, 72 high):
  an empty window, by day in the light and by night in the dark, and the name in Semibold, not in the accent.
- **Cover.** A drawn book with no words on it, only the spine's groove and the light across it: the name stands beside
  it or under it. The spine is on the left for a Latin name and on the right for an Arabic one. It is 115 wide on
  its Collection's page, 96 where it is changed, 46 on My Collections' shelf and 30 in a row.
- **A Collection's search field** is Apple's, in the bar's drawer, as My Notes' is (owner). While words are in it, the
  cover, the name and the description step aside, so the results start under it.
- **The Library's search field** is Apple's, as the Qurʾān tab's is: under the large title, hidden as the page scrolls,
  «Search Library», «Search» at the accessibility sizes. The bar's edge stays soft, with no line under it: iOS draws
  a hard one under a field in the bar unless the page asks for the soft one, as the Qurʾān tab does. Touched, the page
  stays until a letter is typed; then the results take its place: Programs, Notes, Adhkar, the first three of each and
  «All N» (owner). An āyah or a sūrah named gives the Programs that hold it, and the Qurʾān itself is searched on its
  own tab. Back comes to the same results; ✕ brings the Library back.
- **No Search tab** (owner): each tab searches what it holds, the Library and the Qurʾān.

### The ring and the progress line

- **Ring.** One ring everywhere. The band is a tenth of its width, with round ends, starting at the top. It is in
  `.primary` on a track of `.primary` at 25 %. Widths: 20 on a wide card, 22 on a large one, 28 in Contents, 34 beside
  the words being said. The number in it is Bold, at half the ring's width (owner). It grows with the text. Under
  Increase Contrast the track is a thin line in `.primary`.
- **A ring held** grows to 88 over the text after 0.3 s, in from the screen's edge, and fills in the accent: an empty one
  takes 1.5 s. Full, the Practice is complete. Let go of before, nothing is recorded.
- **Progress line.** In the reading screen's bar, in `.primary` on the ring's track. It adds up the part said of every
  Practice, each weighing the same, so only counting moves it and a swipe never does (owner).

### The reader

A Program and the Qurʾān are read in one reader with three views, **Lines, Scroll and Page**. A Program opens on Lines at
first and on the view chosen last after that. The Qurʾān read freely opens on Page every time (owner).

- **Lines.** One text stands in the middle of the screen, and one too tall for that starts 24 under the bar, clear of its
  blur (owner). Those before are `practice-past` and those after `practice-next`, blurred by 1.3 more with each step
  away, up to three steps (owner). On the plain page they have the same two strengths of `.primary`. In English those
  before and after show the translation alone, and the Arabic and the transliteration come with the one being said
  (owner). Where there is no translation they show the Arabic. They are cut at three lines.
- **Scroll.** Every text one under the other, its number first in the small grey, a separator 24 in between two, and 24
  above and below each. A Program's name stands at the head of the list, and goes to the bar once it is scrolled away.
- **Page.** A Program has one Practice a page, turned as a book in the app's language. The Qurʾān has the printed page,
  below.
- **A Practice** is its words, then where they are from, then the count line: the ring with its number, what it means in
  words, and the menu button at the far end. That button is a circle of `Color(.tertiarySystemFill)`, 34 wide like the
  ring, grows with it, and takes touches over 44. Only the one beside the words being said can be pressed in Lines.
- **The bar** has the system's soft edge. In Lines the drag moves the words and the list never scrolls, so the list stays
  scrolled by a point, as iOS draws the edge only over a scrolled list (owner).
- **The foot of Page** stands on the screen while the pages turn under it, and has no ground: the words fade out over the
  32 above it. It holds the ring, the next Practice's first words and the ⋯, or for the Qurʾān the ⋯ alone.
- **A touch and hold on a text** opens its ⋯ menu in all three views. In Lines, where the whole screen is held, the
  words are lifted on a card of their own.
- **What is done with** is dimmed to 0.45 in Scroll, a complete Practice and an āyah already read alike, and to 0.6 under
  Increase Contrast. A Practice that can still be counted is not.
- **End box.** It floats 16 in from the sides. It is not a sheet, and nothing dismisses it. In Lines the list stops above
  it, so the last Practice never rests under it. What passes there is not seen through it. Under Increase Contrast it has
  an edge of 1 in `.primary`. On the plain page it is `Color(.secondarySystemBackground)`, in the phone's light or dark.
  Read Again is as wide as Done, 12 beside it, and `.bordered` like Later (owner): tinted `.primary` over a picture and
  `.gray` on the plain page.
- **Contents of a Program.** One box of `Color(.secondarySystemBackground)` on a page of `Color(.systemBackground)`. The
  ring of a row checks that Practice and takes it back, as the menu's first place does, and the sheet stays open. The
  rest of the row goes to it and closes the sheet (owner). A dhikr goes by its whole first line, which runs out under
  the fade, and wraps whole at the accessibility sizes. VoiceOver says it whole too. It is never cut after some number
  of words, and a new Program takes a typed name (owner).
- **Notice.** After Copy and Add to a Program a glass capsule with a symbol and the words stands at the foot:
  `document.on.document.fill` for 1.5 s after Copy (owner), a tick for 3 s after Add, which has a name to read
  and begins under a closing sheet. It takes no touch.

### Themes & Settings

- **The sheet** is a `Form` on glass with the handle and two heights: whole, as tall as what it holds, and the views, the
  grounds and the brightness, to which it drops when a ground is chosen. With VoiceOver or Switch Control it stays whole.
  Nothing dims the page, and a touch there closes the sheet and does nothing else. × and the title, Title 3 Semibold,
  stand at the leading side, and the rest scrolls under them. The sheet keeps the phone's light or dark, never the
  reading's forced dark (owner).
- **The views** are the large segmented control, each with its symbol before its word: `text.aligncenter`, `scroll` and
  `book.pages`, turned in Arabic (owner). The control holds a word or a picture, so both are one picture: 13, Medium,
  6 between.
- **The grounds** are one row that slides, 96 × 84 each and 284 × 92 at the accessibility sizes, 10 apart, with the
  `tile` corner and their name on them (owner). The chosen one keeps its size: a ring of 3 in `.primary` on its edge, and
  its picture 6 in. The plain one has an edge in `.separator`, a colour one of its text at 25 %.
- **Which grounds.** First Picture, the Program's own, then Default, the plain page, then the four colours. A Program has
  the other pictures after them. The Qurʾān takes no other Program's picture. Read freely it has no picture, so its row
  begins with Default (owner).
- **Chosen at first.** Picture in a Program. The Qurʾān read freely starts on Linen in a new install, and stays on
  Default where the app was already in use (owner).

### The muṣḥaf

- **The Qurʾān tab's list** goes under the bar with the soft edge, as Today's does (owner). iOS takes the hard one there
  by itself, with a line. Contents keeps that one: its rows would show through its switch.
- **The Qurʾān tab** reads, from the top: the large title, the search field, Your Programs, Bookmarks, then Sūrahs |
  Juzʾ (Apple's large segmented control, 46 tall, its words at Apple's size: owner) 32 above the list. The switch scrolls with the page and is
  not held (owner).
- **Your Programs** is one row that slides: wide cards 330 across (`Size.cardInRow`), 10 apart, so the next one
  shows, and Add a Qur’an Reading at its end; alone, Add takes the column's width. From the first accessibility size
  the cards stack at the column's width.
- **Bookmarks** is one row of tiles 250 by 58 (330 at accessibility sizes, without the sign): Continue Reading first,
  the newest free place only, then the āyāt kept. «All» stands on the heading when there is a bookmark.
- **The Qurʾān tab's search field** is Apple's, in the bar's drawer under the large title, which stands as high as
  Library's (owner). It hides as the page scrolls and is back at its top (`.automatic`, owner). iOS lays that title out
  folded on a tab's first page, and again once the text size changes, until it is pulled down, so the page pulls itself
  then (`LargeTitleUnfolding`). Touched, iOS takes the field to the top with its close button, and the page stays as it
  is until something is typed; the results then take its place (owner).
- **A folding juzʾ.** One arrow turns in place, the box opens under its heading, and what is below moves with it as one,
  with the one spring.
- **The lines of a page** are 1.777 of the text's size apart, as the King Fahd Complex prints them, and a sūrah's banner
  and its basmala take one line each, so every page keeps one size (owner). The banner is the frame of the Complex's
  Warsh muṣḥaf in lines of the text's colour, as wide as the text by a longer cartouche, and 1.3 tall, so the marks the
  line under it raises stay clear (at-Tawbah's come nearest); its name is QUL's header face at 1.05. The basmala's ink is
  9.29 wide.
- **A page turns** as Apple Books' Fast Fade (owner): a swipe either way fades to the next page in 0.2 s as soon as it is
  clear, without waiting for the finger to lift. With VoiceOver and Switch Control the pages slide, as those turn them by
  scrolling.
- **A page that cannot be drawn whole** is not drawn. It says so and offers Try Again.
- **A share in Page.** Turning to a later page marks the page left as read. After a jump ahead, from Contents or Search,
  turning marks nothing until the reader touches an āyah's end sign, or goes back with ↩ (owner).
- **The foot** has the ⋯ at the trailing corner, and after a jump ↩ at the leading one until a page is turned; in a
  share, ahead of what is read, it stays until the place is marked too. Both are glass circles of our own, 50 wide, since
  the system's bottom bar stays light over Slate. On the black page the glass is only a faint circle, as Apple's own is.
- **An āyah held** is lifted by the system, in its place, on a plate the shape of its lines: 6 wider each side, 4 taller
  at the head and foot, corners 10. The plate is the page's own ground; in the dark the next grey up, where black on
  black would only cut its neighbours. Of an āyah much taller than the screen only the lines about the finger lift, since
  the system shrinks what does not fit. The menu follows the phone.
- **The place marked** is a line under the āyah's end sign, 16 by 3, in the sign's own colour. The sign is touched
  within 44. The mark moves without a notice, and VoiceOver says «Read up to Āyah {n}» (owner).
- **What was looked up** stands in full ink, and the rest of its pages in the colour of what is read. A sūrah's banner and
  basmala go with the āyah under them.
- **In Lines and Scroll** a sūrah begins with its name in Title 2, Semibold, then the basmala, centred. In English an
  āyah is its Arabic over its translation.

## Do's and Don'ts

- Do use Apple's part first, and ask what it lacks before drawing one.
- Do keep one main button to a screen.
- Do let the words being said be the brightest thing on the screen.
- Do keep the Qurʾān and the adhkār easy to tell apart: by the script, the reference and the calligraphy.
- Don't copy a size out of Figma, and don't replace a look drawn there with a material or a colour of your own.
- Don't write a hex, an opacity or a corner in a view when the system or this file has a name for it.
- Don't put decoration around sacred text: no frame, texture, glow or ornament.
- Don't rank, reward or count days: no streak, badge, confetti or score.
- Don't add a theme, or a light and dark switch. The phone decides.
- Don't use colour as the only sign of anything.

What may be shown at all is not decided here: see [the rules](docs/rules.md) and the
never-list in them.

## Motion and Haptics

Apple's parts move as they do. A card opens with the system's zoom (`.navigationTransition(.zoom(sourceID:in:))`) and
a row with its push. For the rest:

- **Progress moves to its new place** (owner). The ring's arc and the line in the bar go there with the one spring, and
  the number in the ring rolls in 0.2 s, so a quick hand can still read it. At the last count the ring closes, the number
  goes, and the filled tick grows in from 0.6 after 0.1 s. The words beside it fade. Under Reduce Motion all of it
  changes at once.
- **One spring, with no bounce:** `.smooth(duration: 0.35)`. What is dragged follows the finger.
- **A Practice is one text wherever it stands** (owner). Before and after it is scaled, never set in a
  smaller size, so its lines stay as they are while it grows into place.
- **A swipe between Practices in Lines is one movement, and the finger drives it** (owner). As the next one comes it
  grows and its other lines appear, in step with the way still to go, and dragging back closes it. The Arabic fades and
  scales in from its foot, the transliteration and the count from their top, and the last line shown fades out. It is
  lit, and the one being said dimmed, as soon as letting go would move. Letting go finishes the same movement at the
  finger's speed, with a spring of 0.5 s, and a swipe given up goes back with the same spring, however short it was.
- **What a swipe needs:** about 60 of the finger, or half the way where that is shorter, with 0.5 s of its speed counted
  in. One swipe moves one Practice. Only a text taller than the screen scrolls, and a scroll never runs on into the next
  one.
- **After a Practice's last count** there is a rest of 0.4 s, in which the ring closes, then the next one rises (owner:
  0.8 was too long). Touches count nothing in that rest and for 0.65 s after it, and a touch in that time does not make
  it longer (owner). A touch on a Practice already complete goes on at once, to the next one left, or where none is left
  to the one after it, and from the last to the end (owner). While a finger drags the list it does not go on by itself;
  let go of, it rests again.
- **The end box** rises 24 and fades in, then is still.
- **Under Reduce Motion** every move of ours is a cross-fade.
- **Haptics** through `.sensoryFeedback`, all gentle (owner). A count is a soft `.impact` at 0.4, a Practice's last a
  solid one at 0.6, the sitting's last a soft one at 1, a swipe to another a solid one at 0.3, and the start of a hold on
  the ring a solid one at 0.5. The reader can make them lighter or stronger, or turn them off.

No loop, no parallax, and nothing that moves for decoration.

## Symbols

SF Symbols, in the weight and size of the text beside them, and one symbol for an act everywhere: before choosing one,
search the code for the act. The one that is not Apple's is the Qurʾān's calligraphy (`QuranTab`), on the tab and
on what stands for the Qurʾān.

## Arabic and Right to Left

- Use leading and trailing, never left and right. Arabic is designed beside English and not after it.
- **These turn:** a symbol that shows going back or on, and the progress line.
- **These stay:** the ring, which goes clockwise; a tick, a clock, the sun; an arrow that points at a real place on
  the screen.
- Digits follow `@Environment(\.locale)`.
- Between small facts English has "·" and Arabic has its own comma.

## Accessibility

A screen is not finished until it holds at the largest text size, in both languages, in the light and the dark.

| Setting | What we do beyond the system |
|---|---|
| Increase Contrast | Second lines over a picture in `.primary`; the Practices before and after at 60 % and not blurred; a flat tone behind text on a picture |
| Reduce Transparency | The reading screen on its picture's solid colour; the Practices before and after not blurred |
| Differentiate Without Color | A found word is underlined |
| Bold Text | Every text but the Qurʾān's faces |
| Smart Invert | Pictures, covers and the Qurʾān's calligraphy take `.accessibilityIgnoresInvertColors()` |

A card or a row is one stop for VoiceOver, and no act needs a drag, a hold or a swipe.

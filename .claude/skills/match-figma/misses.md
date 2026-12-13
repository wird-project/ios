# What a quick look misses

Each was found in this app or in its Figma file. The marks in brackets are what `spec.js` prints.

## On the screen as a whole

| What | How to see it | Seen in |
|---|---|---|
| **The space between things** | `gap`, `pad` and `@x,y` in the `flat` run, then the step in `DESIGN.md` § Layout | Today's cards stood 12 apart instead of 10, and its boxes had no space inside |
| **A margin added twice** | A heading or shelf inside something that has the margin already | Today's headings; 60 of the card before showed on the shelf instead of 44 |
| **The bar and the title** | Large or inline, what stands at each end, what is in the bar only after scrolling | Existing Program had a small title; the Qurʾān tab had one it should not |
| **The states nobody opened** | Every row of the screen's table in `screens.md`, not the first | Two empty pages; a tile's chosen look |
| **What moves, and what moves it** | `motion.md` and `changes/`, then the app with animations on (`-uiTesting` turns them off) | The reading screen's progress line moved on a swipe, and only counting may move it |
| **Edges that line up** | The same `@x` in the `flat` run for a box, a slider and tiles under each other. A list row's own insets move one of them | Themes & Settings: the slider and the tiles stand 10 in from the boxes |
| **The sitting or list of one** | Its own frame: a title with nothing under it is larger, a number is gone | The reading bar of a Program with one Practice |
| **Where a touch leads** | `changes/`. Where no line says it, ask the owner | The rows under a prayer were said to open the Program's page, and no line said so |
| **A sheet and a frame that differ** | Read both, and tell the owner | In English the Practices beside the one being said: the sheet had Arabic, the frame English |

## On a part, common

| What | How to see it | Seen in |
|---|---|---|
| **An Apple material for a drawn ground** | `fx LAYER_BLUR` or `BACKGROUND_BLUR` under a black fill: a picture blurred, then darkened. `.thinMaterial` over it goes grey or nearly black | The wide card, the chip, the capsule on a large card |
| **A list's defaults** | Compare the page title's size, the section headings' style, where a separator starts and ends, whether the last row has one, the symbols' size, the chevrons | Edit My Wird, Existing Program, the Qurʾān tab |
| **An Apple part where the design has its own** | Look for the empty and the nothing-found frames. They are words only, high under the title: never `ContentUnavailableView` | Existing Program, Bookmarks |
| **A system large title at the largest text** | The frame wraps it, the system ends it in «…». A `ToolbarItem(placement: .largeTitle)` with the reader's own `dynamicTypeSize` wraps | Existing Program |
| **States in hidden layers** | `HIDDEN`, `props{visible←…}`: a tick, a switch, Reduce Transparency, Increase Contrast | The wide card's solid ground |
| **The part as the screen uses it** | `overrides`: a screen switches layers on and off, and changes fills and widths. The main component's defaults are not what shows | Today's Morning card has no ring before it is begun; the card in the end box has none at all |
| **What follows the reader, drawn once** | The frame shows one example. The part's row in `components.md` says whether it is fixed or follows the Program, the language or the choice | The Automatic ground's tile always shows the same two pictures |
| **The sample rows** | Read every row of the frame, not the first: each may show another state | Existing Program's «From Thursday Maghrib» line |
| **The largest text is another layout** | A variant of its own: no small picture, no limit of lines, a larger ring, the column's width. Symbols stop at about twice their size | The wide card; the red minus in Edit My Wird |
| **A setting forgotten in one of several views** | Each view that draws small text or a picture reads the setting itself. Search for its siblings and compare | The place in the reading bar under Increase Contrast |
| **«Small and grey» without its style** | `vars{fontSize=Size/…}` names the text style where the layer has none. `readable-grey` and `.secondary` are two colours | The numbers in Contents |
| **A value taken from the part's first use** | Read the second place's own layers | A fade of 28 is the bar title's; other cut text has 96 |
| **Arabic is drawn by hand** | The Arabic variant has its order, paddings and gradients turned already. Build one layout with leading and trailing; turn nothing twice. A blurred ground does not turn | The capsule's ground, mirrored to the wrong side |
| **A drawn height is a minimum** | `minHeight`, `h:HUG`. Widths hug up to a `maxWidth` | The chip with two lines |

## On a part, rare, and each cost a round or would

- **The blur is on the group and the opacity on the words alone.** A past Practice: its count line has an opacity of its
  own.
- **A blur in Figma is not SwiftUI's number.** Multiply it by 0.435 for `.blur(radius:)`: a layer blur of 3 is 1.3. Taken
  as 3 it hid the count under a past Practice.
- **The wash is already in the picture.** The reading grounds in Figma are blurred and darkened: adding either doubles
  it. Ours (`reading-*`) are only blurred.
- **One blurred picture for two parts.** Each part blurs the view at its own size, with some of it past every edge. A
  stretched one has other colours.
- **The ground is another picture than the card's.** The wide card's and the chip's are the view in the window, not the
  room around it.
- **A crop held at the top.** `IMAGE CROP` with its matrix: the square cover is the upper three quarters of the window.
  `.scaledToFill()` takes the middle.
- **The fade belongs to the words, not to the card,** so it grows with them.
- **A fade drawn in the page's colour** is right on one ground only. Build it as a mask.
- **Two see-through layers add up.** Look at all the layers of one shape, from the bottom to the top.
- **A cut text has its own direction.** An Arabic line in the English app is cut at its end, on the left. With leading and
  trailing alone it loses its first words, and here those may be sacred text.
- **A drawn `Shape` turns in Arabic by itself.** Look whether the Arabic frame turns it: a ground's tile does not.
- **The stroke is inside the edge, and the chosen one shrinks what it holds.** A ground's tile keeps its size when
  chosen: the ring is on its edge and the picture is smaller.
- **A nested text held at a smaller size** (`MODE Dynamic Type:AX3` inside AX5), or bound to no size at all.
- **A sign over the part that takes no room:** the separators, a link's touch area, the wide card's small picture.
- **Two looks that seem one.** The Today page's headings are drawn on the screen and are not the «Titles» part.
- **Dark frames with the light accent.** Our own colours have one mode in the file.
- **Text with «TRUNC»** ends in «…» in Figma. In the app it wraps or fades.
- **Contrast repaired by darkening the look.** If white text fails on a ground, the ground is probably built wrong:
  compare it before adding black.
- **A picture the owner chose, made again by a script** that makes them all. Look at `git log` of an asset before
  replacing it.

## Rules that stand far from the part they govern

In the design's handoff, whose place `CLAUDE.local.md` names:

| When the part has | Read |
|---|---|
| Rows, separators, chevrons | `changes/look.md` V26 |
| An empty page or no results | V29 |
| Any text | V30 (what changes at each size; the whole rulebook is where `CLAUDE.local.md` says) and V36: no «·» left at a line's end, each fact takes its own line |
| Text on a picture | V5 and V33, the last sentence: a flat tone behind it under Increase Contrast |
| Small grey text, or words on the accent | V35 |
| A symbol that points or turns | `tokens.md` § Symbols: the ones marked **turns** |
| A spoken label | `spoken.md` rule 2: joined with commas, «·» is not spoken. A label made from the visible line breaks this |

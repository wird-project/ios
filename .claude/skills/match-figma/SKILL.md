---
name: match-figma
description: Match what is built to the Figma design, from the layers and not from a screenshot - a whole screen, its layout, states, bars, sheets and movement, or a single part. Use before building or changing any view in Wird/, and when asked to review, check or fix how something built looks or behaves against the design («not like the design», «inconsistent», «compare with Figma»).
---

# Match Figma

Most of what the owner sent back had been built from a screenshot of its frame. A picture shows what is on the surface;
the **layers** say what makes it: which ground, which blur, which states are hidden. So the layers are read first, and
what was built is measured against them last.

This holds for a **screen** as much as for a part. A screen of right parts is still wrong when their order, the space
between them, the bar, a state or a movement is not the design's.

**Building or changing a view:** all the steps. **Reviewing a built one:** steps 1 and 2, then 4 and 5, with the code
as the third column of the table.

**It needs two private things:** the Figma file «Wird», and the design's handoff, whose place `CLAUDE.local.md` names. The
sheets named below (`components.md`, `screens.md`, `tokens.md`, `motion.md`, `spoken.md`, `changes/`, `copy/`) are the
handoff's. Without them, build from `DESIGN.md` and the screens that are built, look at every state as in step 4, and
report that nothing was compared with the design.

## 1. Who decides

A line in `DESIGN.md` marked «(owner)» wins over everything here. Then:

| What | Who |
|---|---|
| **The look:** ground, blur, colour, opacity, gradient, text style and weight, symbol, how a picture is cropped, the order, which elements and states there are | **Figma's layers** |
| **The sizes:** corners, gaps, paddings, widths, heights, the ring's widths | **`DESIGN.md`**; where it has none, Apple's value, then its nearest step |
| What the file can't hold: the accent in the dark, Increase Contrast | `DESIGN.md`, then `tokens.md` § The reader's settings |
| Bars, lists, sheets, menus, switches | Apple's part. What it draws is still compared: title size, heading style, separators, symbol size |
| How the look is made | Us. A live blur in Figma is a picture blurred beforehand here (`DESIGN.md` § Elevation & Depth) |
| Which picture a Program has, sacred text, names, counts | Never the frame: it holds samples. The picture is in `ProgramPicture.swift`, the rest in the corpus |

Figma has a blur of its own picture where an Apple material looks like the shortcut: build the blur. Where `DESIGN.md`
has another look than the layers and no «(owner)», correct it there in the same commit.

`components.md` says what a part holds, when, and what it follows, which no layer says: read its row for every part. Its
numbers and colours are older than the file for several parts, so those come from the layers. When two sources
disagree and the table does not settle it, build neither silently: tell the owner both values and where they stand.

## 2. Read the layers

Node ids: parts in `components.md`, frames in `screens.md`. Read them with the `figma-console` MCP, and only read:
never a tool that changes the file. `figma_get_status` first; if it is not connected, ask the owner.

The two scripts in `scripts/` read the layers. Run one with `figma_execute`, `timeout` 60000: its `code` is
`const arg = {…};` and then the script's whole text.

| `arg` | Script | Gives |
|---|---|---|
| `{"id":"<a set>"}` | `spec.js` | a set: its variants, with their ids |
| `{"id":"<a variant>"}` | `spec.js` | a variant: every layer, hidden ones too, and each colour in light and dark |
| `{"id":"<a screen>","flat":1}` | `spec.js` | a screen: what stands where, its parts unopened |
| `{"id":"<a sheet>","kit":1,"max":600,"depth":16}` | `spec.js` | a sheet: its rows stand inside Apple's part. Long |
| `{"id":"<a screen>"}` | `overrides.js` | what this screen changes on our parts, in a sheet too |

A picture: `figma_capture_screenshot` with `scale` 3. The result names the PNG it saved.

**The screen first.** List every row of its table in `screens.md`: each is a state (empty, scrolled, one thing in it,
something said, a menu open, after a removal, the largest text). Run `spec` with `flat` and `overrides` on each one that
differs. Note what stands on it from top to foot, the space between, what the bar holds, and what is missing in which
state. What a frame can't show is in the sheets: what a touch does and where it leads in `changes/`, the movement in
`motion.md`, the words in `copy/`, the spoken side in `spoken.md`.

**Then its parts.** Run `spec` on the set, then on every variant the app can reach: each state, Arabic, and the largest
text size.

Write the table, in the conversation and not in a file, the screen's own lines before its parts':

| Layer or state | Look, from Figma | Size, from `DESIGN.md` | SwiftUI |
|---|---|---|---|

Go through [misses.md](misses.md) with the table in hand. It lists what a quick look misses, the common first and then
the rare.

*Done when* every state in `screens.md` and every layer the script printed, `HIDDEN` ones included, is a line in the
table or is named as not built and why, and every line of `misses.md` has been held against the screen and its parts.

## 3. Build

From the table. Look in `Wird/Shared` and `Wird/Design` first. A part used in a second place is checked against
that place's layers too: its size, blurred picture or fade may be another one there.

## 4. Compare

In the running app on the simulator `Wird`, which other sessions use too: ask before taking it.

1. **The same thing on both sides:** the same picture, state, language and text size. Launch arguments put the app in a
   state (`Debug/UITestLaunch.swift`), and `-AppleLanguages "(ar)"` in a language. `-uiTesting` clears the place and the
   reading settings kept on that simulator, so say so when you ask for it. The frame's picture is often a
   sample, so compare with the picture's own set in Figma, «Window / name».
2. **At full size.** `xcrun simctl io <id> screenshot` gives 3 pixels to a point. Crop the part out of that, and look at
   the crop beside the Figma picture. A shrunken or joined picture hides 2 points and a tone.
3. **Measure each ground and flat colour.** Crop the same patch, free of text, from both and bring them to one size:
   ```sh
   magick compare -metric MAE app.png figma.png null:     # the number in brackets × 255
   ```
   Above 2 of 255 is a miss: the chips the owner sent back were 3 to 15 off, and about 1 once they were right.
   Cut both to one width, as the part fills it, and never squeeze one: a right chip read 2.7 squeezed and 1.9 cut from
   the middle.
4. **The whole screen beside its frame,** from top to foot and scrolled: the order, the space between, the margins, the
   bar, what shows at the edges. Then use it: each touch, sheet, menu and movement against its line in the table.
5. **Every state** in the table once, in English and in the light. Then one change at a time: Arabic, dark
   (`simctl ui <id> appearance dark`), the largest text (`content_size accessibility-extra-extra-extra-large`),
   Increase Contrast (`increase_contrast enabled`), Reduce Transparency. Put each back after.

*Done when* each line of the table has been seen in the app, and each ground and colour has its number.

## 5. Report

«Matches» is said of a line that was measured or seen in step 4, with its number. Say what differs, what differs on
purpose and who decided it, and name what was not compared.

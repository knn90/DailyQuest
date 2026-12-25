---
name: DailyQuest
description: A warm paper ledger for the day's tasks — mark the day, keep the streak.
colors:
  ink-slate: "#2B3440"
  ink-slate-dark: "#F4F6F8"
  graphite: "#6B7683"
  graphite-dark: "#8A93A0"
  warm-paper: "#FAF7F2"
  warm-paper-dark: "#14171C"
  ledger-green: "#52B583"
  marker-orange: "#F26834"
  correction-red: "#D64545"
  correction-red-dark: "#F26D6D"
typography:
  largeTitle:
    fontFamily: "SF Pro Rounded"
    fontSize: "34pt"
    fontWeight: 700
  title:
    fontFamily: "SF Pro Rounded"
    fontSize: "28pt"
    fontWeight: 600
  headline:
    fontFamily: "SF Pro Rounded"
    fontSize: "17pt"
    fontWeight: 600
  body:
    fontFamily: "SF Pro Rounded"
    fontSize: "17pt"
    fontWeight: 400
  bodyEmphasized:
    fontFamily: "SF Pro Rounded"
    fontSize: "17pt"
    fontWeight: 600
  caption:
    fontFamily: "SF Pro Rounded"
    fontSize: "12pt"
    fontWeight: 400
  footnote:
    fontFamily: "SF Pro Rounded"
    fontSize: "13pt"
    fontWeight: 400
rounded:
  small: "3pt"
  card: "12pt"
  capsule: "999pt"
spacing:
  xs: "4pt"
  sm: "8pt"
  md: "12pt"
  lg: "16pt"
  xl: "24pt"
  xxl: "32pt"
components:
  button-primary:
    backgroundColor: "{colors.marker-orange}"
    textColor: "{colors.warm-paper}"
    typography: "{typography.body}"
    rounded: "{rounded.capsule}"
    padding: "12pt 0"
  button-secondary:
    backgroundColor: "transparent"
    textColor: "{colors.ink-slate}"
    typography: "{typography.body}"
    padding: "8pt 0"
  checklist-item-row:
    backgroundColor: "{colors.warm-paper}"
    textColor: "{colors.ink-slate}"
    typography: "{typography.body}"
    rounded: "{rounded.card}"
    padding: "8pt 12pt"
  checklist-item-row-off-schedule:
    backgroundColor: "{colors.warm-paper}"
    textColor: "{colors.graphite}"
    typography: "{typography.body}"
    rounded: "{rounded.card}"
    padding: "8pt 12pt"
  streak-badge:
    backgroundColor: "{colors.ledger-green}"
    textColor: "{colors.ink-slate}"
    typography: "{typography.caption}"
    rounded: "{rounded.capsule}"
    padding: "4pt 8pt"
  streak-badge-muted:
    backgroundColor: "{colors.graphite}"
    textColor: "{colors.graphite}"
    typography: "{typography.caption}"
    rounded: "{rounded.capsule}"
    padding: "4pt 8pt"
  stat-tile:
    backgroundColor: "{colors.ledger-green}"
    textColor: "{colors.ink-slate}"
    typography: "{typography.headline}"
    rounded: "{rounded.card}"
    padding: "8pt 0"
  weekday-chip-selected:
    backgroundColor: "{colors.marker-orange}"
    textColor: "{colors.warm-paper}"
    typography: "{typography.caption}"
    rounded: "{rounded.capsule}"
    padding: "8pt 0"
  weekday-chip:
    backgroundColor: "transparent"
    textColor: "{colors.ink-slate}"
    typography: "{typography.caption}"
    rounded: "{rounded.capsule}"
    padding: "8pt 0"
  schedule-chip-selected:
    backgroundColor: "{colors.marker-orange}"
    textColor: "{colors.warm-paper}"
    typography: "{typography.caption}"
    rounded: "{rounded.capsule}"
    height: "44pt"
  schedule-chip:
    backgroundColor: "transparent"
    textColor: "{colors.ink-slate}"
    typography: "{typography.caption}"
    rounded: "{rounded.capsule}"
    height: "44pt"
  heatmap-cell-filled:
    backgroundColor: "{colors.marker-orange}"
    rounded: "{rounded.small}"
    size: "16pt"
  heatmap-cell-empty:
    backgroundColor: "{colors.graphite}"
    rounded: "{rounded.small}"
    size: "16pt"
  banner-nudge:
    backgroundColor: "{colors.ledger-green}"
    textColor: "{colors.ink-slate}"
    typography: "{typography.body}"
    rounded: "{rounded.card}"
    padding: "12pt"
---

# Design System: DailyQuest

## Overview

**Creative North Star: "The Warm Paper Ledger"**

DailyQuest is a hand-kept paper checklist rendered in software. The ground is warm off-white paper, the text is ink slate, and structure comes from hairline rules — the way a ruled notebook divides a page. Nothing floats. Nothing glows. You come to the page twice a day, make a mark, and close it.

The type is SF Rounded end to end, which is what keeps the ledger from feeling clerical. Rounded terminals, generous vertical padding, and capsule shapes make the whole surface soft-edged and unhurried: a page that is patient with you. Two chromatic colors do all the emotional work — Ledger Green marks what is done, Marker Orange marks what to do next — against a palette that is otherwise entirely paper and ink.

The system explicitly rejects two neighboring worlds. It is not a **gamified RPG**: despite the product name, there are no XP bars, level badges, trophies, or confetti — accomplishment is shown as accumulated continuity, never as points awarded. And it does not apply **loud streak pressure**: no red alarm states, no countdowns, no shame-framing of a missed day. The one nudge in the product ("Get back on track — don't miss twice.") sits on a soft green banner, not a warning.

**Key Characteristics:**
- Warm paper ground (`#FAF7F2`), never pure white
- SF Rounded at every level, always via text styles so Dynamic Type scales
- Flat by default — hairline strokes and tonal fills instead of shadows
- Exactly two chromatic colors: green means *done*, orange means *do*
- Soft-edged geometry: 12pt cards, capsules for anything badge-shaped
- Both appearances are first-class; every color carries a light and dark value

## Colors

A paper-and-ink neutral base carrying exactly two chromatic signals, each with a single job.

### Primary
- **Marker Orange** (`#F26834`): the act-now signal, identical in light and dark. It appears on the primary button, the selected weekday chip, and every filled heatmap cell. It is the only color that ever means "this is where you go next."

### Secondary
- **Ledger Green** (`#52B583`): the completion signal, identical in light and dark. Never used at full strength — it appears at 40% behind stat tiles and streak badges, and at 50% behind the get-back-on-track banner. Its softness is deliberate: completion should feel confirmed, not congratulated.

### Neutral
- **Ink Slate** (`#2B3440` light / `#F4F6F8` dark): all primary text, plus the check-badge stroke and checkmark glyph. A blue-leaning near-black, warmer against paper than true black would be.
- **Graphite** (`#6B7683` light / `#8A93A0` dark): secondary text, cue-time subtitles, chevrons, and — at low opacity — every border and empty heatmap cell in the system.
- **Warm Paper** (`#FAF7F2` light / `#14171C` dark): the single background value. Cards and rows sit on the *same* value as the page; separation comes from the hairline, not from a fill change.

### Tertiary
- **Correction Red** (`#D64545` light / `#F26D6D` dark): inline validation errors only. It never appears as a destructive-button color — system destructive roles handle that.

### Named Rules

**The Two-Signal Rule.** Green means *done*, orange means *do*. Neither color decorates. If a new element needs color and it is reporting neither completion nor the next action, it stays in the neutral ramp.

**The Same-Paper Rule.** Rows, cards, and banners are drawn on the same background value as the page. Separation is a 1pt Graphite stroke at 20% opacity — never a lighter or darker fill. A card that needs a different fill is either a stat tile (green at 40%) or it is wrong. Reach for `.cardSurface()` rather than hand-rolling the fill-plus-stroke; the reused opacities live on `theme.opacities` (`hairline`, `hairlineDashed`, `tonalFill`).

**The No-Hex Rule.** Colors resolve per interface style through `Color.dynamic(light:dark:)` in `DesignSystem+Color.swift` and are read via `@Environment(\.theme)`. Never write a literal color at a call site; a hardcoded hex breaks Dark Mode silently.

## Typography

**Display Font:** SF Pro Rounded
**Body Font:** SF Pro Rounded
**Label/Mono Font:** none — the system is single-family

**Character:** One family, seven roles, no exceptions. SF Rounded's soft terminals carry the entire warmth of the product; the palette can stay near-neutral because the letterforms are already friendly. Weight and size do all the hierarchical work.

### Hierarchy
- **Large Title** (bold, `.largeTitle`): navigation large titles on top-level screens.
- **Title** (semibold, `.title`): onboarding screen headlines and the empty-state headline.
- **Headline** (semibold, `.headline`): stat-tile values and section headers in the catalog.
- **Body** (regular, `.body`): task titles, button labels, banner copy — the default for everything readable.
- **Body Emphasized** (semibold, `.body`): section toggles ("Not scheduled today"), chevrons, and the widget's remaining-count line.
- **Caption** (regular, `.caption`): cue times, schedule summaries, streak counts, stat-tile labels, validation errors.
- **Footnote** (regular, `.footnote`): the smallest supporting text.

### Named Rules

**The Text-Style Rule.** Every font is `.system(<text style>, design: .rounded)` — a text style, never a fixed point size. Dynamic Type must scale the whole interface. The one deliberate exception is the check glyph in `CheckBadge`, which is sized to its 28pt circle.

**The One-Family Rule.** No second typeface, ever — not for numerals, not for a display moment. If something needs to feel different, change weight or size, not family.

## Layout

A single-column vertical scroll on a 4pt grid: `xs` 4 · `sm` 8 · `md` 12 · `lg` 16 · `xl` 24 · `xxl` 32.

Today is a `ScrollView` with `md` (12pt) screen padding and `sm` (8pt) between rows, with `md` between major blocks (banner, list, off-schedule section). Rows use `sm` vertical and `md` horizontal internal padding. Onboarding screens use the looser `lg` (16pt) page padding and `xl` (24pt) block rhythm, since they carry one idea per screen. The editor is a system `Form` with compact section spacing.

Content is laid out inside safe-area insets; the heatmap is the one full-bleed element, given the sheet's whole width via zeroed row insets. Width adaptation is handled by `ViewThatFits`: the heatmap renders as a fixed grid when it fits and falls back to a trailing-anchored horizontal scroll when it doesn't. There are no breakpoints — the layout is a single column at every size.

**The 4pt Rule.** Every gap and inset comes from the spacing scale. If a value isn't on the scale, it is a bug — with two documented exceptions: the 2pt gap inside a row's title/subtitle stack, and the heatmap's 3pt cell gutter.

## Elevation & Depth

Flat by default. App-drawn surfaces cast no shadow at all — depth reads from three devices instead: a 1pt Graphite stroke at 20% opacity around rows and cards, a tonal fill (Ledger Green at 40–50%) for surfaces that carry meaning, and a dashed 1pt stroke at 40% for rows that are deliberately inactive today.

System-provided elevation is welcome: sheets, popovers, context menus, and confirmation dialogs lift the way iOS lifts them, with system materials. That is the platform's depth, not ours.

### Named Rules

**The Flat-Ink Rule.** No custom `shadow`, no glow, no gradient, no glassmorphism on any surface the app draws itself. Depth is a stroke or a tonal fill. If a surface needs to lift, it should probably be a sheet.

**The Dashed-Absence Rule.** A dashed border means *not in play today*. It is the visual grammar for the not-scheduled-today rows, and it should not be borrowed for decoration.

## Shapes

Two radii and a capsule. Cards, rows, banners, and stat tiles use 12pt continuous corners; heatmap cells use 3pt, just enough to soften a stamped square without reading as a dot. Anything badge-, chip-, or pill-shaped is a true capsule: the primary button, streak badges, and selected weekday chips.

Circles appear twice, both times for the same idea — a mark you make. `CheckBadge` is a 28pt stroked circle that fills with green when checked; the weekday chip is a circle that fills with orange when selected.

Corners are always `style: .continuous`. Nothing in the system uses a square corner.

## Components

The implementation in `ios/Packages/Core/Sources/Core/UI/DesignSystem` is the source of truth for every value below. `DesignSystemCatalog.swift` (DEBUG) renders live token specimens in both appearances — use it to eyeball changes rather than trusting this prose.

### Buttons
- **Shape:** full capsule.
- **Primary:** Marker Orange fill, Warm Paper label, Body type, full width, 12pt vertical padding. One per screen, and only for the forward action.
- **Secondary:** no fill, no border — Ink Slate text with 8pt vertical padding. Used for skip/dismiss beneath a primary.
- **Toolbar:** SF Symbols glyphs only (`plus`), no label text, always with an accessibility label.
- **States:** no hover model. Confirmation is haptic and symbolic, not chromatic — a medium impact haptic on completing a task, and the SF Symbol's own `.bounce` effect.

### Task Row (signature component)
The product's core object. A borderless capsule-free 12pt card on the same paper as the page, outlined by a 1pt Graphite stroke at 20%. It carries **two independent tap targets**: the whole left region (check icon + title + cue time) toggles completion, and the trailing region (streak badge + chevron) opens the editor. Both are `.plain` buttons with `contentShape(Rectangle())` so the target is the full region, not the glyph.

Off-schedule rows are the same card with three changes: a dashed 40% stroke, Graphite title text instead of Ink Slate, no check icon at all, and a muted streak badge. They are visibly still yours, visibly not today's.

### Check Mark
Two variants exist. `CheckBadge` in Core is a 28pt circle stroked in Ink Slate, filling with Ledger Green and a bold checkmark glyph when checked. The Today row uses a lighter-weight variant: an SF Symbol swapping `circle` → `checkmark.circle.fill` with `.symbolEffect(.bounce)` and `.contentTransition(.symbolEffect(.replace))`.

### Streak Badge
A caption-size capsule pairing `flame.fill` with the count. Active: Ledger Green at 40% with Ink Slate text. Muted (off-schedule rows, where nothing is at stake today): Graphite at 15% with Graphite text. The flame is the only metaphorical icon in the system.

### Stat Tiles
Three equal-width 12pt cards on Ledger Green at 40%, each a Headline value over a Caption label, centered. Used only in the task editor's progress section. An unavailable value renders as an em dash (—), never as `0`.

### Heatmap
A GitHub-style contribution grid: seven fixed rows (one per weekday), weeks flowing left to right as columns. 16pt cells, 3pt gutters, 3pt corners. Completed days fill Marker Orange; a scheduled-but-missed day is Graphite at 25%; an unscheduled day is Graphite at 8%. Three states, one dimension — the grid never encodes intensity by shade.

### Inputs / Fields
System `Form` rows: `TextField`, `Toggle`, `DatePicker`, all unstyled. The system's own field appearance is the appearance. Validation errors appear as Caption text in Correction Red directly beneath the field that caused them — never as an alert, never as a red border.

### Weekday Picker
Seven equal-width circular chips carrying `veryShortStandaloneWeekdaySymbols`. Selected: Marker Orange fill with Warm Paper text. Unselected: clear fill with Ink Slate text. Each carries the full weekday name as its accessibility label and `.isSelected` when active.

### Schedule Chips
Two equal-width capsule chips, `Daily` and `Weekly`, heading the editor's Schedule section; at most one is selected. Selected: Marker Orange fill with Warm Paper text. Unselected: clear fill, Ink Slate text, 1pt Graphite stroke at 20%. Caption type, 44pt tall, `.plain` buttons with `contentShape(Rectangle())`, `.isSelected` when active.

### Navigation
`NavigationStack` with a large title on Today; the editor is a sheet with an inline title and system `Cancel` / `Save` toolbar placements, Save disabled until valid. Destructive actions route through `confirmationDialog` with shared copy from `DeleteChecklistItemConfirmation`. Row-level secondary actions (Archive, Delete) live in a `contextMenu`.

### Widget
The same tokens, rendered in miniature across four families (small, medium, circular, rectangular). `containerBackground(theme.colors.background, for: .widget)` puts the widget on the same warm paper as the app. It shows the streak badge and the remaining count — never a progress ring, never a percentage.

### App Icon
A **Q monogram** — the product's initial as a heavy ring with a capsule tail cutting through its lower right. The ring is Ink Slate on Warm Paper; the tail is Marker Orange. It is the one mark in the system that is a letterform rather than an object, and the only place orange appears without meaning *do next* — on an icon it is the brand's warmest colour, not a signal.

Three appearances ship as authored 1024pt assets, wired through the asset catalog's `luminosity` appearances rather than derived by iOS:

- **Light** — Ink Slate ring on Warm Paper, Marker Orange tail.
- **Dark** — Ink Slate Dark ring on Warm Paper Dark, tail unchanged. The counter goes to the page colour, so the ring reads as drawn rather than filled.
- **Tinted** — grayscale on black: white ring, mid-grey tail, so the system's tint keeps the tail distinct from the bowl.

The mark carries no ruling, no tick and no shadow. Its geometry is externally authored; the PNGs in `AppIcon.appiconset` are the source of truth and must not be retouched or regenerated in code.

## Do's and Don'ts

### Do:
- **Do** read every token from `@Environment(\.theme)`; it is available everywhere with no root wiring.
- **Do** use text styles (`.system(.body, design: .rounded)`), so Dynamic Type scales the interface.
- **Do** keep both appearances first-class — every new color needs a `dynamic(light:dark:)` pair, and both get eyeballed in `DesignSystemCatalog`.
- **Do** honor **The Two-Signal Rule**: green for done, orange for do, neutral for everything else.
- **Do** register new tokens in `DesignSystemCatalog` so the living catalog stays complete.
- **Do** give every tappable region `contentShape(Rectangle())` and a 44pt-minimum target — sized on the control's own frame, since a parent's padding lies outside its hit area — and label composite rows with `.accessibilityElement(children: .combine)`.
- **Do** use `.cardSurface()` for any row or card, so the Same-Paper Rule can't drift by hand.
- **Do** reach for system components first — `Form`, `Toggle`, `DatePicker`, `contextMenu`, `confirmationDialog`, SF Symbols.

### Don't:
- **Don't** add a custom shadow, gradient, glow, or blur to an app-drawn surface (**The Flat-Ink Rule**).
- **Don't** write a literal color or a fixed point size at a call site (**The No-Hex Rule**, **The Text-Style Rule**).
- **Don't** introduce a second typeface (**The One-Family Rule**).
- **Don't** give a card a fill that differs from the page unless it is a green-tinted meaning surface (**The Same-Paper Rule**).
- **Don't** add gamification chrome — XP bars, levels, trophies, confetti, quest-log framing. Continuity is the reward.
- **Don't** use red, countdowns, or loss-framed copy for a missed day. The nudge is green and says "don't miss twice."
- **Don't** use a square corner or a non-`.continuous` radius.
- **Don't** put a value off the 4pt spacing scale (**The 4pt Rule**).

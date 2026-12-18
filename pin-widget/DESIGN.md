---
version: alpha
name: Corner Nook
description: "A friendly, photo-first iOS style for small private circles: a cool mist-grey canvas, borderless white surfaces, heavy SF Rounded headings, and photographs whose bottom-leading corner is bitten out so the author's white pill nests inside the picture's own silhouette. Chrome is black, white and grey; the photos bring the colour; a single tomato red marks what is new, live or yours to do."
colors:
  primary: "#15171C"
  accent: "#FF5533"
  light:
    canvas: "#ECEEF2"
    surface: "#FFFFFF"
    well: "#E1E4EA"
    hairline: "#D9DCE3"
    ink: "#15171C"
    text: "#2A2D34"
    secondary: "#6A6F7A"
    tertiary: "#A3A8B2"
    accent: "#FF5533"
    accent-soft: "#FFE2DA"
    friend-butter: "#F8D66B"
    friend-sky: "#9CC7FF"
    friend-mint: "#9EE2C1"
    friend-lilac: "#CDBBFF"
    friend-peach: "#FFB999"
    friend-rose: "#FFA3BB"
  dark:
    canvas: "#0F1114"
    surface: "#1B1E23"
    well: "#262A31"
    hairline: "#2F343C"
    ink: "#F3F4F6"
    text: "#DFE1E6"
    secondary: "#9499A3"
    tertiary: "#636872"
    accent: "#FF6A4A"
    accent-soft: "#47211A"
    friend-butter: "#F8D66B"
    friend-sky: "#9CC7FF"
    friend-mint: "#9EE2C1"
    friend-lilac: "#CDBBFF"
    friend-peach: "#FFB999"
    friend-rose: "#FFA3BB"
typography:
  display: { fontFamily: SF Pro Rounded, fontSize: 34px, fontWeight: 800, lineHeight: 1.05, letterSpacing: -0.8px }
  figure: { fontFamily: SF Pro Rounded, fontSize: 64px, fontWeight: 800, lineHeight: 1.0, letterSpacing: -2.5px }
  caption-hero: { fontFamily: SF Pro Rounded, fontSize: 23px, fontWeight: 700, lineHeight: 1.2, letterSpacing: -0.4px }
  day-head: { fontFamily: SF Pro Rounded, fontSize: 21px, fontWeight: 700, lineHeight: 1.15, letterSpacing: -0.3px }
  card-title: { fontFamily: SF Pro Rounded, fontSize: 17px, fontWeight: 700, lineHeight: 1.2 }
  pill-name: { fontFamily: SF Pro Rounded, fontSize: 14.5px, fontWeight: 700, lineHeight: 1.1 }
  body: { fontFamily: SF Pro, fontSize: 15.5px, fontWeight: 500, lineHeight: 1.35 }
  meta: { fontFamily: SF Pro, fontSize: 13px, fontWeight: 500, lineHeight: 1.3 }
  eyebrow: { fontFamily: SF Pro Rounded, fontSize: 13.5px, fontWeight: 700, lineHeight: 1.2 }
  chip: { fontFamily: SF Pro Rounded, fontSize: 12.5px, fontWeight: 700, lineHeight: 1.0 }
  tab: { fontFamily: SF Pro Rounded, fontSize: 10.5px, fontWeight: 700, lineHeight: 1.0 }
rounded:
  photo-hero: 34px
  photo: 30px
  photo-small: 26px
  nook: 20px
  card: 30px
  tile: 26px
  day-tile: 11px
  pill: 9999px
spacing:
  margin: 20px
  nook-gap: 7px
  author-pill: 146px x 44px
  avatar-nook: 40px
  card-padding: 16px
  card-gap: 10px
  section-gap: 22px
  dock-height: 64px
---

# Design System: Corner Nook (iOS)

All dimensions are iOS points (front matter writes `px`; 1px = 1pt). Reference device: iPhone 17 Pro, 402pt wide. Fictional product: **Crumbs**, a one-photo-a-day journal shared with six close friends.

Source: https://stringers.io/styles/cards/corner-nook.md
Reference image: https://stringers.io/styles/refs/corner-nook.jpg

## 1. Visual Theme & Atmosphere

Corner Nook is what a private photo app looks like when the pictures do all the talking. The canvas is a cool mist grey (`#ECEEF2`) — a touch blue, never cream — and everything that sits on it is either a photograph or a borderless white surface. There are no hairline borders and almost no shadows; separation comes from the grey/white step alone, so the screen reads clean and airy.

The signature move is **the nook**. Every photo is a large continuous-radius rectangle with its bottom-leading corner *bitten out*: a concave, filleted notch cut from the picture's silhouette. Inside that notch, with a 7pt gap of canvas all round, nests a white capsule carrying the friend's avatar, name and time. The author isn't a label laid over the photo and isn't a row beneath it — they are tucked into the picture's own outline, the way a thumb covers the corner of a print. Small photos use the same cut for a 40pt avatar alone. The cut reappears once in chrome: the black streak card bites its top-trailing corner to hold a tomato flame badge.

Type is SF Pro Rounded, heavy and tight, for anything that names a thing (screen titles, day heads, numbers, pills); plain SF Pro medium for sentences. Colour discipline is strict: ink black, white, three greys, and a single **tomato** (`#FF5533`) reserved for *new / live / your turn*. Friend identity colours are six pastels used only inside avatars.

**Key Characteristics:**

- Cool mist canvas `#ECEEF2`; pure white borderless surfaces; no card hairlines
- Photos with a bitten bottom-leading corner (NookShape) and a nested white author capsule, 7pt gap
- Compact variant: 40pt avatar nested in a 47pt square nook
- SF Pro Rounded 700–800 for names and numbers; SF Pro 500 for sentences
- One accent — tomato `#FF5533` — for unseen rings, the live day dot, today's tile, the Drop pill, the send button
- Six pastel avatar discs with dark same-hue initials; no photo avatars
- Dark glass chips (black 34% over ultra-thin material) for place and count on top of photos
- Split floating dock: white capsule with four tabs + separate 64pt black camera disc with a tomato dot
- Heavy radii everywhere (26–38pt), continuous corners

## 2. Color Palette & Roles

### Ink & neutrals

- **Ink** `#15171C`: display titles, numbers, selected tab, the camera disc, the streak card, the "All six" filter pill, data bars.
- **Text** `#2A2D34`: captions and note sentences.
- **Secondary** `#6A6F7A`: eyebrows, timestamps, sub-labels, deltas.
- **Tertiary** `#A3A8B2`: unselected tabs, placeholders, dashed outlines, weekday initials.

### Surfaces

- **Canvas** `#ECEEF2` — the only background; also the selected-tab well *inside* the white dock and the bar track inside white cards.
- **Surface** `#FFFFFF` — author capsules, cards, stat tiles, chips in the filter row, the dock, reply field.
- **Well** `#E1E4EA` — meta chips that sit directly on canvas.
- **Hairline** `#D9DCE3` — only for "seen" avatar rings and dashed future-day tiles. Never a card border.

### Accent discipline

- **Tomato** `#FF5533`: unseen-moment ring (2.5pt), 8pt live dot before "Today", today's calendar outline, the `Drop` pill, the send disc, the flame badge, the leading bar in a ranking, and my own reaction count. At most three tomato elements visible per screen.
- **Tomato soft** `#FFE2DA`: background of a reaction pill I tapped. Nothing else.
- **Friend pastels**: butter, sky, mint, lilac, peach, rose — avatar fills only, each with a dark initial of the same hue. Never used for bars, chips or text.

Contrast: Ink on Canvas 15.6:1; Text on Surface 13.6:1; Secondary on Surface 5.1:1; white on Tomato 3.2:1 (bold 15pt+ labels and glyphs only).

## 3. Typography & Hierarchy

| Role | Font | Size | Weight | Tracking | Use |
|---|---|---|---|---|---|
| Display | SF Pro Rounded | 34pt | 800 | −0.8 | Screen title: Today, Journal, November |
| Figure | SF Pro Rounded | 64pt | 800 | −2.5 | Streak number on the ink card |
| Tile Figure | SF Pro Rounded | 28pt | 800 | −0.8 | Small stat tiles |
| Hero Caption | SF Pro Rounded | 23pt | 700 | −0.4 | The moment's caption on detail |
| Day Head | SF Pro Rounded | 21pt | 700 | −0.3 | Today / Yesterday in the journal |
| Card Title | SF Pro Rounded | 17pt | 700 | 0 | Card and section heads |
| Pill Name | SF Pro Rounded | 14.5pt | 700 | 0 | Name in the author capsule |
| Eyebrow | SF Pro Rounded | 13.5pt | 700 | 0 | Date above the title, in secondary |
| Body | SF Pro | 15–15.5pt | 500 | 0 | Captions under photos, notes |
| Meta | SF Pro | 12.5–13.5pt | 400–500 | 0 | Times, counts, sub-labels |
| Chip | SF Pro Rounded | 12.5pt | 700 | 0 | Glass chips, meta chips |
| Tab | SF Pro Rounded | 10.5pt | 700 | 0 | Dock labels |

Principles: rounded names things, plain sans says things. Sentence case only — no all-caps, no letter-spaced eyebrows. Every time and count uses `.monospacedDigit()`. Captions stay to one line in feeds and are allowed three lines only on detail.

## 4. Component & Surface Craft

- **NookShape**: rounded rectangle (radius 26 / 30 / 34 / 38 by size) with one corner removed. The notch equals the nested element plus 7pt on both axes; all three notch corners (two convex, one concave) share a 16–20pt fillet drawn with tangent arcs, so the cut reads as moulded, not masked.
- **Author capsule**: 146 × 44pt white capsule flush to the photo's bottom-leading bounds; 32pt avatar at 6pt inset, name (Pill Name) over time (SF 11.5 medium, secondary). No shadow.
- **Avatar nook**: 40pt pastel avatar with a 2.5pt white ring, in a 47pt notch. Used for two-up and three-up photos.
- **Glass chip**: 28pt capsule, black 34% over ultra-thin material, white 12.5pt rounded bold, optional 11pt glyph. Top corners of photos only, 14pt inset.
- **Friend row**: six 52pt slots; ring = tomato 2.5pt (unseen), hairline 2pt (seen), tertiary 1.5pt dashed with avatar at 40% (not yet dropped).
- **Prompt card**: white, 28pt radius, 12pt padding — 54pt dashed square with a plus, a title and a single-line meta (never wraps), tomato `Drop` capsule 42pt tall.
- **Reaction pill**: 30pt white capsule, emoji + rounded bold count; mine = tomato-soft fill, tomato count.
- **Split dock**: white capsule (6pt inner padding, four 52pt tabs, selected tab in a canvas-grey inner capsule with ink glyph) and, 10pt to its right, a detached 64pt ink disc with a white camera and a 14pt tomato dot. Shadow `ink 10% / r22 / y10` — the only shadows in the system belong to floating bars.
- **Circle buttons**: 44pt white discs on canvas; 42pt white-92% discs on photos.
- **Felt card**: white, 26pt radius, 12pt padding — three overlapping 30pt avatars with 2pt white rings, a one-line Pill Name summary over a meta line, and three 15pt emoji set 2pt apart (never overlapping) at the trailing edge.
- **Reply bar**: 56pt white capsule with placeholder and three quick emoji, plus a 56pt tomato send disc.

## 5. Layout, Spacing & Rhythm

- Screen margin 20pt (detail tightens to 12pt so the photo runs nearly edge to edge).
- Title block sits 6pt under the safe area: eyebrow, then Display directly beneath with 1pt gap; actions right-aligned as 44pt discs.
- Photo heights: hero 318pt, journal lead 250pt, two-up 196pt, three-up 150pt, detail 440pt.
- Card gap 10pt; section gap 22–24pt; caption sits 8–10pt under its photo with a 4pt leading inset so it aligns with the notch's fillet rather than the hard edge.
- Bottom content inset 120pt; a 110pt canvas fade sits under the dock so scrolling content dissolves instead of colliding.
- Journal rhythm: one full-width lead, then a two-up pair, then the next day head — never two full-width photos back to back within a day.

## 6. Data, Media & Interactive States

- **Photos** are the only saturated surfaces. Each gets a faint radial lens vignette (black 0 → 22%) so white chips and the bitten corner stay legible on bright images. A photo that carries an overlaid white caption (the Today hero) adds a bottom scrim, black 0 → 50% over its lower 40%, clipped to the same NookShape.
- **Streak card**: ink NookShape, 172pt tall, top-trailing 55pt notch holding a 48pt tomato flame disc; white 64pt figure, 60%-white supporting copy.
- **Stat tiles**: 81pt white tiles, 26pt radius: 28pt figure, secondary delta top-right (`+21`, no arrows, no red/green).
- **Month wall**: 7-column grid, 36pt tiles, 6pt gaps, 11pt radius. A day with a moment shows its photo as the tile; a missed day is a canvas-grey tile with its number; future days are dashed hairline; today gets a 2.5pt tomato outline offset 4pt outside the tile.
- **Ranking bars**: 12pt capsules on a canvas track inside a white card; ink fill, leader in tomato; avatar and name left, monospaced count right.
- **Page indicator** (detail): white 6pt dots in a black-30% capsule, current dot stretched to 18pt.
- **Pressed**: scale 0.97, no colour change. **Selected filter**: ink capsule with white label; unselected = white capsule with avatar.
- **Empty day**: the prompt card alone, dashed square pulsing once; no illustration.

## 7. Do's & Don'ts

**Do**

- Cut the nook from the photo's silhouette and leave a true 7pt canvas gap around the nested capsule.
- Keep chrome monochrome and let photographs supply the colour.
- Spend tomato only on new, live, or the user's own action.
- Keep white surfaces borderless and shadowless; let the mist/white step separate them.
- Use rounded heavy weights for names and numbers, plain sans for sentences.

**Don't**

- Don't overlay the author as a badge on top of the picture or move them to a row below — they live in the nook.
- Don't add a second notch to the same photo; one bite per picture.
- Don't use friend pastels outside avatars, or tomato as a large background.
- Don't draw card hairlines, drop shadows under photos, or gradients on chrome.
- Don't use warm cream canvases, serif type, all-caps labels or system grouped lists.

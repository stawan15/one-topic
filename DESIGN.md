# One Topic — Design Brief: “Signal Print”

**Status:** proposal for Gemini to implement  
**Scope:** public UI (Today, News deck, Brief, Archive, Subscribe, About)  
**Keep:** Thai/English switching, 90-second brief, swipe decks, filters, existing data and routes.

---

## 1. Concept

A calm, phone-first newsroom that feels like a Thai risograph print shop crossed with a cyber alert desk. Paper, ink, one red signal, mint for cyber. Photo-led swipe cards, editorial type, hard shadows, stamped labels.

One Topic should feel **quiet until it matters** — not another purple gradient news app.

---

## 2. Palette

### Light mode

| Token | Hex | Use |
|---|---|---|
| `paper` | `#F5EFE3` | page background, warm newsprint |
| `surface` | `#FFFCF5` | cards, sheets |
| `ink` | `#141513` | headlines, borders, primary text |
| `ink-soft` | `#3B3933` | body text |
| `muted` | `#6E675B` | secondary text |
| `line` | `#DDD2BF` | 1px dividers, card borders |
| `signal` | `#E23A2E` | active states, CTAs, live dot, emphasis |
| `signal-deep` | `#A9251B` | small red text on paper (better contrast) |
| `mint` | `#B8F2D0` | cyber chips and backgrounds only |
| `mint-ink` | `#0C4F35` | text on mint |
| `saffron` | `#F2B84B` | reading time, highlights |
| `sage` | `#3F5C4F` | science/wellness accents |

### Dark mode (phase 2)

| Token | Hex |
|---|---|
| `night` | `#0D0F0D` |
| `night-surface` | `#161916` |
| `bone` | `#F4EFE3` |
| `night-muted` | `#A39B8D` |
| `night-line` | `#2B2F2A` |
| `night-red` | `#FF5A3C` |
| `night-mint` | `#A9F0C6` |
| `night-saffron` | `#F6C15B` |

### Category dots

Tiny 6px dots only, not large color fills.

| Category | Dot |
|---|---|
| World | `#E23A2E` |
| Politics | `#141513` |
| Technology | `#2F6BFF` |
| Cyber | `#19A974` |
| Science | `#0E7C86` |
| Business | `#B7791F` |
| Health | `#D6336C` |
| Sports | `#2B8A3E` |
| Culture | `#7048E8` |
| About | `#6E675B` |

**Rules:** max 3 brand colors per screen. Red is for action/urgency; mint only for cyber/data. Never mint text on cream. Never use red for long body text; use `signal-deep`.

---

## 3. Typography

| Role | Font | Notes |
|---|---|---|
| English display | **Newsreader** 600/700 | editorial news serif, `-0.02em` tracking |
| Thai display | **Noto Serif Thai** 600 | line-height 1.35, no letter-spacing |
| English body/UI | **Inter** 400/500/600 | compact, clean |
| Thai body/UI | **IBM Plex Sans Thai** 400/500/600 | line-height 1.75 |
| Metadata / CVE / counts | **IBM Plex Mono** 500 | 11px, uppercase for EN, `0.14em` tracking |

Self-host the WOFF2 files in `priv/static/fonts` if possible.

### Scale

- Hero: 64/1.0 desktop, 40/1.08 mobile
- Headline: 36/1.1
- Card title: 28–32/1.15
- Body: 17/1.65 (Thai 1.75)
- Meta: 11/1.2 mono
- Small print: 12/1.5

**Bilingual rule:** never uppercase or letter-space Thai. Use `:lang(th)` overrides.

---

## 4. Shape, borders, motion

- Radii: `12px` controls, `24px` cards, `32px` hero, `999px` pills.
- Borders: `1px solid line`; dark `1px solid night-line`.
- **Hard print shadow:** `4px 4px 0 #141513` on primary buttons and selected cards. No soft glows.
- Buttons: 48px tall on mobile, pill, ink background + paper text; hover translates 1px and shrinks shadow.
- Chips: 40px pill, mono 11px, dot + label; active ink/paper, inactive paper/ink border.
- Motion: `220ms cubic-bezier(.22,1,.36,1)` for cards, `120ms` buttons, `400ms` page rise, image reveal 500ms. Respect `prefers-reduced-motion`.
- Swipe: card rotates up to 8°, stamped labels appear while dragging. Optional haptic `navigator.vibrate(8)` at threshold.

---

## 5. Screens

### A. `/news` — hero screen

- Header: wordmark left, **EN / ไทย** segmented switch right, thin date line.
- Filter row: **ทั้งหมด / ไทย / ต่างประเทศ / ไซเบอร์**; cyber chip gets a mint dot.
- One large card at a time, stacked 3 deep: offset 10px, rotate ±1.2°, scale 0.97, opacity 0.5.
- Card anatomy:

```text
[ source · category dot · 2h ]        [TH]
[ 42% image, object-cover                 ]
[ headline, display, 3 lines              ]
[ summary, 3 lines, muted                 ]
[ อ่านต้นฉบับ → ]              [03 / 36]
```

- Image top 42%, full-bleed, thin ink border; source/category chip over the image top-left.
- Swipe stamps: left drag shows a red outlined **NEXT** stamp; right drag shows a mint/ink **BACK** stamp. Rotated −12°, rubber-stamp texture.
- No image: category riso illustration on paper/mint gradient, not a gray box.
- Controls: back / read original / next; progress `03 / 36` in mono.
- Bottom dock: floating, 4 tabs, active red dot, safe-area padding.

### B. `/` — front page

- Wordmark “One Topic.” with a **red period**.
- Kicker: `วันนี้ / TODAY` + date.
- Hero daily brief card: 90-sec pill, category dot, big headline, summary, “Read the brief” red button; image or category illustration.
- Below: horizontal **“ข่าวล่าสุด”** strip of 3 small news cards with 64px thumbnails.
- CTA: “ปัดอ่านข่าวทั้งหมด” → `/news`.
- End line: “จบแล้ว เรื่องเดียวก็พอ / That’s today. One topic is enough.”

### C. Brief `/topics/:slug`

- 680px reading column; huge headline; standfirst; meta row (category dot, date, read time, level).
- Optional hero image with source caption.
- **What happened**: numbered list, red `01 02 03`.
- **Why it matters**: paper-deep box with a red left rule.
- **Words to know**: ticket-stub rows, term left, definition right.
- **Source**: footer stamp with a red dot; “อ่านต้นฉบับ”.
- 1 min / 3 min segmented toggle; Listen as a waveform icon button.
- 2px red reading progress at the top.

### D. Archive

- “Index” heading, not a card grid: numbered rows `01`, date, category dot, title, read time.
- Hover: title shifts to red, row background lightens.
- Filter chips; dashed dividers; no images.

### E. Subscribe / About

- Subscribe as a poster: **“One email. One story. 90 seconds.”** with a perforated ticket motif; email input as a bottom-border line; red pill button; mono small print.
- Success: a stamped **CONFIRMED** ticket.
- About: 3 principles in a 3-column grid; riso globe/card illustration; source list; “A human publishes every brief.”

### F. Header + nav

- Header 56px: wordmark + language switch; no mobile nav row.
- Bottom dock: Today / News / Archive / Subscribe; active red dot; labels in Thai/English; hide on admin.
- Admin: keep functional, align tokens, no illustration.

---

## 6. Artwork system

**Style name: Riso Newsroom.**

- 2-color risograph: ink `#141513` + signal red `#E23A2E` on cream `#F5EFE3`; mint `#B8F2D0` only for cyber.
- 45° halftone dots, cut-paper shapes, 1–2px misregistration, subtle paper grain, registration marks.
- No gradients, no 3D, no gloss, no generic AI blobs, no neon purple.
- News photos: publisher images only. Crop 4:3/16:9, thin ink border, warm grade; cyber cards get a mint corner tab/overlay, not a full duotone.
- Fallback art: 9 category illustrations, 2-color, 1:1, 1024px.

### Deliverables

1. App icon + wordmark lockup (light/dark).
2. 9 category illustrations: globe, politics, chip, lock/terminal, atom, chart, heart/pulse, ball, mask/brush.
3. Empty states: no news, end of deck, subscribed, 404.
4. 3 textures: paper grain, halftone dots, registration marks.
5. OG/social template 1200×630.
6. About hero + subscribe poster.
7. Optional: loading card-stack animation.

---

## 7. Gemini prompts — artwork

Use one at a time. Keep the palette exact.

### App icon

> Design a minimal app icon for a bilingual Thai/English news app called One Topic. Cream rice-paper background `#F5EFE3`, a bold ink serif numeral “1” `#141513`, and a signal-red period/dot `#E23A2E`. Flat vector, rounded square 1024×1024, generous margins, subtle risograph paper grain. No gradients, no 3D, no gloss, no extra text. Also produce a one-color ink version and a dark-mode version on `#0D0F0D`.

### Category illustration set

> Create a set of 9 square editorial illustrations in a consistent 2-color risograph style: ink `#141513` and signal red `#E23A2E` on warm cream `#F5EFE3`; use cyber mint `#B8F2D0` only for the cyber illustration. Subjects: world/globe, politics/ballot box, technology/microchip, cyber/lock + terminal, science/atom, business/chart, health/heart + pulse, sports/ball, culture/mask + brush. Bold cut-paper shapes, 45-degree halftone dots, slight misregistration, generous negative space, centered, 1024×1024 each. Flat vector, no gradients, no 3D, no text, no watermark.

### News deck empty state

> Editorial risograph illustration for a mobile news swipe deck: a stack of three blank cards, the top card pulled slightly left, a red signal dot and a mint arrow, faint registration marks and dashed rules. Cream paper `#F5EFE3`, ink `#141513`, signal red `#E23A2E`, mint `#B8F2D0`. 4:5, flat vector, halftone, no text, no gradients, no 3D.

### Subscribe poster

> Risograph poster illustration: a newspaper folded into an envelope/ticket, a red stamp, mint accent, cream paper, ink outlines, bold geometric shapes, halftone, registration marks. 4:5, no text except a red dot, no gradients, no 3D, no gloss.

### About hero

> Risograph editorial illustration of a single card with a halftone globe and a red dot, surrounded by faint registration marks and dashed rules. Ink `#141513`, signal red `#E23A2E`, mint `#B8F2D0`, cream `#F5EFE3`. 3:2, flat vector, no text, no gradients.

### Textures

> Two seamless tiles: (1) warm cream `#F5EFE3` paper grain, very subtle, low contrast, 512×512; (2) 45-degree halftone dot pattern in ink `#141513` at 8% opacity, 256×256. No text, no gradients.

### OG template

> 1200×630 editorial social card layout: cream paper background, 1px ink border, red dot top-left, large Newsreader headline placeholder, mono category chip, source line, generous margins, risograph registration marks. No actual text; leave clean placeholder blocks. Flat print style.

### Negative prompt for all

> no gradients, no photorealism, no 3D render, no glossy plastic, no neon purple, no generic SaaS illustration, no stock-photo look, no text, no watermark, no busy background.

---

## 8. Gemini prompt — code implementation

> Redesign the public UI of this Phoenix LiveView app using the “Signal Print” system. Do not change routes, data models, admin behavior, or Thai/English switching. Keep the `/news` and `/swipe` gesture logic.
>
> Add self-hosted fonts: **Newsreader**, **Noto Serif Thai**, **Inter**, **IBM Plex Sans Thai**, **IBM Plex Mono**. Define CSS variables in `assets/css/app.css` under `@theme`:
> `paper #F5EFE3`, `surface #FFFCF5`, `ink #141513`, `ink-soft #3B3933`, `muted #6E675B`, `line #DDD2BF`, `signal #E23A2E`, `signal-deep #A9251B`, `mint #B8F2D0`, `mint-ink #0C4F35`, `saffron #F2B84B`, `sage #3F5C4F`.
>
> Apply: 24px card radius, 1px borders, `4px 4px 0 ink` hard shadows, pill buttons, mono metadata, floating bottom dock, image-led news cards with 42% image height, swipe stamps, Thai line-height overrides, reduced-motion support. Keep 390px mobile free of horizontal scroll and all tap targets ≥44px.
>
> Files to update: `assets/css/app.css`, `lib/one_topic_web/components/layouts.ex`, `layouts/root.html.heex`, `news_live.ex`, `today_live.ex`, `topic_components.ex`, `archive_live.ex`, `subscribe_live.ex`, `about_live.ex`. Run `mix precommit` and fix all warnings. Do not use daisyUI or heavy JavaScript libraries.

---

## 9. Do not

- No glassmorphism, purple SaaS gradients, 3D blobs, or generic AI hero art.
- No full-color card backgrounds everywhere; paper is the base.
- No mint text on cream; no red body text.
- No uppercase or letter-spacing on Thai.
- No AI-generated photos for news; use publisher images.
- No more than 3 brand colors on one screen.
- No tiny 10px body text; meta only.

---

## 10. Build order

1. Tokens + fonts + logo/wordmark.
2. News deck + filters + bottom dock.
3. Today front page + brief article.
4. Archive + Subscribe + About.
5. Category illustrations + empty states + OG template.
6. Dark mode (optional).

---

## Appendix — alternate direction: “Night Wire”

If the product should feel more like a cyber dashboard than a print newspaper:

- Background `#0B0D0C`, panels `#151A16`, text `#F2EDE2`
- Accent `#FF5A3C`, mint `#A8F0C6`, amber `#F5B84B`
- Mono labels, grid lines, terminal-style cards, less paper texture
- Use for a cyber-first audience; less suitable for long Thai reading sessions.

**Recommendation:** Signal Print for the main brand, Night Wire only for a future cyber-specific mode.

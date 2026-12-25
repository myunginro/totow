# UI review and art direction

Reviewed 2026-12-23 from screenshots of the landing, settings, lobby, setup (with preview), simulation lab, nation choice, hand-over and game screens; all nine side panels; card selected, hover, drag; region, army, fleet, summit, draft, enhancement choice and game over. Three setups: 1600x900, a 1280x720 window, and 1600x900 with Interface scale 1.25. Army, fleet, bazaar, summit, choice and game-over states were injected by the screenshot script. No rounds were played. Tooltips, online lobby states and a played-out late game were not looked at.

Screenshots and script: `/private/tmp/claude-501/s/423640535743/scratchpad/uicrit/` (`a_*` = 1600x900, `c_*` = scale 1.25, `b_*` = 1280x720 window, shot before hands were dealt).

Style reference: the "Twilight of the Old World, Vol. I: The Nations, The Kingdom of Calden" plate. It replaces the earlier reference image.

File references are in `godot/`. `ui/game.gd` was being edited by other work while this was written (a region hex view in `ui/region_map.gd` among it), so it is cited by function name; screenshots show the game before those edits.

---

## 0. A game bug found on the way (fix first)

**An all-human game never deals cards.** `App.run_cpus()` only calls `cpu_turn()` when the active seat is a CPU (`ui/app.gd`, `core/match.gd:146`), and `start_round()` is only reached from inside the turn functions. With every seat human (hot-seat, or online with no CPUs), the screen shows an empty hand and Energy 0/3. Seen in `b_start.png`; the deal appears as soon as `start_round()` and `begin_plan()` are called. Fix: have `Match` start the first round itself when no seat is a CPU.

---

## 1. Findings, in priority order

### P0: broken layout and unreadable things

**1. Interface scale 1.25 breaks the game screen.** (Game; `ui/game.gd` `_ready`)
The resource bar runs under the phase panel, so Spies, Renown, Veil and Points are invisible (`c_card_land`, `c_army`). The hand is crushed and overlaps itself, the side panel shows 288 px of content, and on nation choice the third nation and the Back button are off screen (`c_choose`). Positions are computed once in `_ready` from fixed constants (`RIGHT_W 460`, `HAND_H 300`, `TITLE_W 330`).
Fix: build the HUD from anchored containers, let the resource bar shrink or wrap, derive panel width from the viewport (about 24%, 360-460 px), and relayout on `size_changed`. Test at logical 1280x720. A plain 1280x720 window only scales everything by 0.8, which turns 12-14 px text into 10-11 px.

**2. The side panel makes almost everything scroll.** (Game; `ui/game.gd` `_ready`, context panel)
At 1600x900 the view is 468 px tall. Content heights measured: Nations 988, Estates 849, Bazaar 792 (with only two cards), card view 724, army 634, Goods 597. The army's formation buttons are cut in half (`a_army`); attack odds are entirely below the fold.
Fix: let the panel run from y=128 to the Seal button (about 500 px) *and* hide or compact the hand while a panel is open, or run the panel to the bottom and move Seal and Discard left of it (about 750 px). Then compress content with the icons in section 3.

**3. The side panel overflows the screen and changes width with its content.** (`ui/game.gd` `_ready`, `_line`)
`RIGHT_W` is 460 but the panel measured 460, 466, 472 or 478 px depending on content; at 478 it ends at x=1606 on a 1600 screen and the right frame line is clipped. Caused by the fixed 440 px wrap width plus frame padding and scrollbar.
Fix: no fixed `custom_minimum_size.x` in `_line`; use `SIZE_EXPAND_FILL` with autowrap.

**4. Text sits on top of frame lines.** (several screens)
- "Plan your orders" and "Ready 0/6" are crossed by the phase panel's inked rule (content margin 10 inside a 22 px frame, the `sp` panel in `ui/game.gd` `_ready`).
- LineEdit and SpinBox use `panel_single` with 14 px slices in a 25 px field, so the corner diamonds cover the values: the "6" in Nations is hidden, "Player47" and the IP address lose their first letter (`a_setup`, `a_lobby`, `a_sim`).
Fix: phase panel content margin of at least 16; a separate input style (single 1 px ink line, underline only, no diamonds).

**5. Raw internal names are shown to the player.** (game, choices)
"P0 Capital", "P0 Farmland", "P0 Coal" on the map, cards and panels; "Squadron in Sea0"; enhancement choice reads "arcane", "chancery_desk", "counting_house" (`ui/game.gd` `_show_choice`).
Fix: generate real place and sea names; give each `ENH` entry a display name.

**6. Digits and letters are confused.** (all screens)
IM Fell has only old-style figures: 0 is a small circle identical to "o", 1 looks like a small capital I. "P0" reads "Po", "Discard pile 0" reads "o", costs and tables are hard to scan.
Fix: a second font with lining tabular figures for all numbers and body text (section 2.2).

**7. The flowery face is used for everything.** (`ui/fm.gd:52-83`)
The default font is IM Fell Regular; every button, tab, table header, drop-box heading, score name and estate name is IM Fell small caps; tooltips, checkboxes, the log, point sources and card text are IM Fell *italic* at 12-16 px. Small-caps button labels such as "Public works contract (16 Gold)" are especially weak.
Fix: IM Fell only for screen titles, panel headings, card names and pull quotes, never below 18 px. Everything else in the body face.

**8. White boxes on cream paper.** (art)
16 of 27 unit paintings have no alpha (Janissaries, Akinci Raiders, Balloon Corps, Cossack Host, Condottieri, Dhow Raiders, Free Pike Companies, Grand Bombards, Musketeers of the Crown, Raid Barques, Rail Guns, Rocket Batteries, Samurai Retainers, Silver Guard, Ushkuiniki, Veche Militia). They are drawn unframed in the army strip and nation plates (`ui/game.gd` `_army_view`, `ui/choose.gd`). All 16 `people`, 8 `wonders`, 5 `landmarks` and every `actions`, `events`, `works`, `lands` image are opaque white too.
Fix: cut alpha with a soft watercolour edge (batch white-to-alpha from the borders, hand-check pale uniforms and smoke). Then drop `FM.picture`'s box and let vignettes bleed into the paper, as on the reference.

**9. Downscaled art is speckled.** (all portraits, crests, icons)
No texture has mipmaps (`mipmaps/generate=false`); 312 px crests draw at 44-64 px and 128 px icons at 20-34 px. The title-plate crest and leader are visible noise.
Fix: enable mipmaps on `ui/fm/i_*` and `art/fm/**`, use linear-with-mipmaps filtering; author icons as SVG.

### P1: overlap, hierarchy, missing structure

**10. Setup hides the Start button.** (Setup; `ui/setup.gd:30, 88`)
The 820 px options column scrolls; "Start game" and "Back" are cut off below "Preview map". Meanwhile the seats panel is two-thirds empty and the preview panel is a blank box.
Fix: fixed footer bar with Start and Back; two columns of options (World, Terrain); sliders with icons; auto-generate the preview.

**11. Six of the eight menu icons repeat resource icons.** (`ui/game.gd` `MENUS`)
Goods = Grain, Estates = Points (crown), Bazaar = Gold, Veil = Veil Reserve, Score = Renown (wreath), Log = timer (hourglass). Nations uses alliance rings. None has a label; Fog looks like a ninth menu.
Fix: distinct icons (section 3), a short caption under each, fog moved to a map-overlay toggle group (with the planned tile-yield toggle).

**12. The hand is cut off and the selection mark is misaligned.** (`ui/fm_hand.gd` `SINK`, `ui/fm_card.gd:136`)
Card rules text is below the screen edge until hover. The gold "selected" rectangle is offset from the card and reads as a stray beige sheet behind it (`a_card_land`). The hint label sits in the middle of the map with no backing.
Fix: at rest show name, cost and a row of effect icons entirely on screen; replace the rectangle with an inked or washed outline that follows the card.

**13. Drag targets cover each other and the side panel.** (`ui/game.gd` `_start_drag`, `_drop_box`, `a_drag`)
The drag also opens the card view, so the same four actions appear twice; the "Settle…" box overlaps the panel; the ghost card covers the "Produce" text.
Fix: do not open the card panel during a drag; place targets in the map area only; shrink the ghost to a 60 px thumbnail; give each target a large icon.

**14. Selecting a card wastes the panel.** (`ui/game.gd` `_card_view`)
A second copy of the card (already in the hand) pushes the region facts below the fold. The region view is a stack of "Label: a, b, c" sentences.
Fix: remove the duplicate. Lay the region out as: name heading; **top-down hex shape of the region** (requested; check the in-progress `region_map.gd` against this order); tier pips; icon row of yields per territory; enhancement slots; state badges (unrest, restless, cut off); action icons.

**15. Nations is a tall list with ambiguous buttons.** (`ui/game.gd` `_refresh_nations`)
Each red "Declare war" sits under an entry, between two nations, and the column of red dominates the panel. Vask shows a blank where portrait and crest should be.
Fix: one row per nation (portrait, name, relation meter, points, war/ally icon buttons at the right), about 56 px each, war behind a confirm.

**16. Estates and Goods are tables written as prose.** (`ui/game.gd` `_refresh_ledger`, `_refresh_estates`)
Estates repeats a full "… road: …" sentence and a wide "+ (3 Renown)" button per estate. Goods' export rows (label, −, +) are unaligned and below the fold.
Fix: one row per estate with support pips, a renown-cost icon button and a road icon with the text in its tooltip. Put exports as a sixth table column with a stepper; turn the priority dropdown into three draggable icons.

**17. End of game is one line of red italic across the map.** (`ui/game.gd` `_refresh_hand`, `a_gameover`)
Fix: a full results plate (winner's crest and portrait, ranked table, point sources as icons, Return to menu).

**18. Empty or placeholder states.** Log is a blank panel in round 1; Bazaar says one sentence in a 500 px box; draw and discard are 150x200 blank slabs with stacked words ("Draw / pile / 7").
Fix: empty-state vignettes; real card backs with a count badge.

**19. Unstyled Godot defaults.** Grey sliders, grey square checkboxes, invisible white SpinBox arrows, default OptionButton arrows, default-font army count badges on the map, flat grey progress bars in Score.

**20. Simulation lab does not belong to the same game.** (`ui/sim.gd:46-125`)
Navy and tan placeholder colours; the transport bar is clipped by a tan rectangle, cutting its buttons in half (`a_sim`). It also sits on the main menu beside player options.
Fix: restyle, fix the bottom layout, move behind Settings or a developer flag.

**21. Setup map preview is a different visual language.** Flat saturated hexes on dark navy, sans-serif labels, inside an ink frame. Use the paper palette and washes.

**22. Menus have no composition.** Landing is seven identical full-width bars on empty cream. Settings and Lobby are pinned at (80,60) with most of the screen blank (`ui/settings.gd:13`, `ui/lobby.gd:17`).
Fix: centre them; title-page illustration; one primary button; text links for the rest.

**23. Nation choice is three walls of text.** Each plate scrolls; strengths, weaknesses and units (what decides the pick) are below the fold.
Fix: copy the reference layout. Top: crest, name, motto. Middle: units row with "Fig." captions, strengths and weaknesses as two short columns. History and quote behind a "Read more" tab.

### P2: colour and surface

**24. Too beige.** Paper `#eee6d3`, panels the same tone, baked stains and vignette, a beige mat *outside* every ink frame (the slice `panel.png` is fully opaque, giving a double box), and a beige drop shadow. Before exploration about 90% of the game screen is flat cream.
Fix: section 2; white-grey paper, no outer mat, no drop shadow, colour from art and washes. Draw the unexplored map as white paper with a faint graticule and pencil coast sketches.

**25. Paper and frames are stretched bitmaps.** 9-slices of a 192 px painting smear the grain and straighten the wobble on large panels.
Fix: one screen-space paper grain for the whole window; panels draw ink only (section 2.4).

**26. Highlight colours clash.** Selection is a saturated lemon yellow on the map and menu buttons; dimmed overlays turn brown-grey. Use an ultramarine wash for selection and an ink-blue dim at 35%.

**27. The HUD frame is uneven.** Title plate 96 px, phase panel 108 px, resource bar 62 px, three different frame styles (square double, rounded pill, notched plaque). The "Resources" plaque takes 112 px to say what the icons say, and the game's own title is permanently on screen.
Fix: one top rule-bounded header band, as on the reference page: nation crest and name, resources as icon+number(+delta), round and clock at the right like a plate number.

---

## 2. Visual style spec

Target: a printed field-manual plate. White textured paper, black scratchy ink, thin rules, watercolour only in illustrations and small accents.

### 2.1 Palette

| Role | Hex | Replaces / use |
|---|---|---|
| Paper | `#F7F6F2` | `PAPER #eee6d3` |
| Paper shade | `#ECEBE6` | alternate rows, inactive tabs |
| Ink | `#1C1A19` | `INK #2b2418` |
| Ink soft | `#55504B` | captions, secondary text |
| Hairline | `#1C1A19` at 45% | table rules |
| Pencil grey | `#9A9A98` | disabled, unexplored sketch |
| Heraldic blue | `#3F5F86` | selection, primary accent |
| Sky wash | `#B7C7D8` | hover, selection fill at 35% |
| Smoke | `#8C929C` | neutral wash |
| Vermilion / brick | `#B4453A` | war, danger, seal, cost. Use sparingly |
| Ochre | `#C8972F` | gold, points, minister |
| Straw | `#E2C272` | grain, farmland wash |
| Olive | `#6E7D45` | move, gain, confirm |
| Sepia | `#8A6648` | wood, rail, works |
| Veil violet | `#72589A` | magic only |

Nation colours should be muted to the same watercolour saturation, keeping their hues distinct.

### 2.2 Type

In the project now (`ui/fm/fonts/`): IM Fell English Regular, Italic, Small Caps (OFL). There is no readable body face. Add, all SIL OFL:

- **Source Serif 4** (recommended body and numbers): large x-height, optical sizes, lining tabular figures, real semibold and italic.
- **EB Garamond** as the alternative if closeness to the reference matters more than legibility; keep it at 17 px or more and set lining figures through a `FontVariation` OpenType feature.
- Optional: **IM Fell Double Pica / Great Primer SC** for the heavy display titles like "CALDEN".

| Style | Font | Size at 1600x900 |
|---|---|---|
| Display (nation name, screen title) | IM Fell SC | 44-56 |
| Panel heading | IM Fell Italic, ALL CAPS, rule under | 22-24 |
| Card name, sub-heading | IM Fell SC | 18-20 |
| Pull quote, motto | IM Fell Italic | 18 |
| Body | Source Serif 4 | 16-17 |
| Buttons, tabs, table headers | Source Serif 4 Semibold | 15-16 |
| Numbers | Source Serif 4, `tnum` + `lnum` | 17-20 |
| Caption ("Fig. 4. Line Infantry"), tooltip | Source Serif 4 Italic | 14 minimum |

Nothing below 14 px. Drop capitals (IM Fell, 2-3 lines) only on long prose: nation history, event and summit text. In Godot use a `Label` beside a `RichTextLabel`, or a small custom `_draw` with `TextParagraph.set_dropcap`.

### 2.3 Page furniture from the reference

- Section heading: italic capitals, left aligned, a slightly wobbly 1.5 px rule under the full column.
- Tables: horizontal hairlines only, header in capitals, no cell boxes, no vertical lines.
- Icon lists (National Effects, Principal Resources): 40 px inked watercolour icon, bold italic name, one line of description, hairline between entries. Use this for resources, enhancements, estates and card effects.
- Strengths and weaknesses: two narrow columns with plain bullets.
- Illustrations are unframed, edges fading into paper, with a numbered italic caption.
- Running header: "Twilight of the Old World — Vol. I" left, "Pl. IV" right (use for panel name and round number).

### 2.4 Panels, borders, buttons in Godot

- **Paper:** one full-window `ColorRect` with a canvas shader: `#F7F6F2` plus a tiling fibre/grain texture sampled in `SCREEN_UV`, at 4-6% contrast. Panels use the same shader, opaque, so grain never stretches.
- **Ink frame:** a `StyleBox` subclass in GDScript overriding `_draw(to_canvas_item, rect)`: two jittered antialiased polylines (outer 1 px, inner 2 px, 4 px apart), seeded from the rect size so they do not shimmer, slight overshoot at corners, corner flourish textures placed unscaled. `tools/gen_fm_ui.py` `wobble()` already has the maths. Cheaper option: `StyleBoxTexture` with transparent centre and `axis_stretch_*` set to tile-fit, strokes at 2x with mipmaps.
- **Dividers:** the same jittered line in a tiny `Control`, with an optional centre ornament; replaces the stretched `rule.png` and `divider.png`.
- **Buttons:** no filled plate. Single ink line, paper fill; hover adds a sky wash; pressed or selected a blue wash and a heavier line; disabled pencil grey. Primary action (Seal orders) is a brick-red wax-wash shape.
- **Washes:** shader taking a grayscale blot texture plus tint, with noise-displaced edges and darker pooling at the rim. Use behind headings, selected rows, relation meters and nation colour swatches.
- **Meters:** ink outline with a wash fill (scores, Veil, support), replacing flat `ProgressBar` fills.
- **Depth:** no soft drop shadows. An ink frame and white fill separate panels from the map.

---

## 3. Icons needed to cut scrolling and text

SVG on a 64x64 grid, ink line plus one wash colour, readable at 20 px. `(have)` marks existing ones to redraw in the new style.

- **Menus (distinct from resources):** goods (crate or scales), nations (globe with flags), estates (three busts), bazaar (market awning), veil (torn curtain with eye), score (podium), log (quill and book), fog (cloud), tile yields (hex with sheaf).
- **Resources:** gold, grain, steel/iron, fuel/coal, luxuries, works, energy, spies, renown, veil, points (have); "nothing" tile, storage full, shortage warning, income up/down.
- **Card modes:** produce, signature, market day, trade route, covert, intrigue, raise unit, build ship, expedition, settle, set sail, envoy, invest, patronage, play, resolve issue.
- **Buildings and improvements:** next tier, city, fort, port, railway, coastal battery, public works contract, one per enhancement type (26 ids; group them into families if needed).
- **Army:** infantry, artillery, cavalry, landship, ship, strength, move, morale (have); action points, general, five formations, double time, next army, attack odds, attack, engage.
- **Diplomacy:** declare war, alliance, truce, peace terms (six grades as one scale), relations meter, summit, attend, aye, nay, stand ready, refuse call.
- **Region:** tier pips, territory types, unrest, restless, cut off, border dispute, circle favour, landmark, wonder.
- **UI:** close, info, help, back, settings, save, load, random, draw pile, discard, minister star, support pip full/empty, wax cost seal.

---

## 4. New art assets needed

PNG with straight alpha unless noted; author at 2x display size; mipmaps on. All in ink and watercolour with soft edges, original work (do not cut pieces out of the reference plate).

| Asset | Count | Size | Notes |
|---|---|---|---|
| Crests for Delavresse and Vask | 2 | 512x512 | missing; choice screen falls back to the Points crown |
| Leader portraits for Delavresse and Vask | 2 | 384x440 | missing |
| Alpha versions of unit paintings | 16 | existing (about 300x280), ideally 600 wide | list in finding 8 |
| Alpha versions of people, wonders, landmarks, actions, events, works, lands | about 90 | existing | batch process, then hand-check |
| Frame corner flourishes, column divider, heading-rule ends | 1 set | SVG, or 128x128 | |
| Paper grain | 1 | 1024x1024 seamless greyscale | |
| Watercolour blots and edge masks | 8 | 512x512 greyscale | tinted by shader |
| Icons | about 110 | SVG | section 3 |
| Card backs: draw and discard | 2 | 640x920 | |
| Card faces redrawn (land, court, intrigue, issue, signature) | 5 | 640x920, transparent window | less empty lower half, effect-icon row |
| Unique court card pictures | up to 62 (about 16 shared now) | 552x400 | by priority: cards seen most |
| Title-page illustration (city, river, smoke) | 1 | 2400x1000 | landing |
| Setup and lobby vignettes | 2 | 1200x600 | |
| Results plate art (victory, defeat) | 2 | 1600x900 | |
| Empty-state vignettes (log, bazaar, no selection) | 3 | 600x360 | |
| Unexplored-map sketch marks (compass rose, sea serpent, pencil mountains) | 1 set | 256-512 | |
| Own art for national units and ships that now reuse a base type | optional, later | 600x500 | large set |

---

## 5. Suggested order of work

1. Deal cards in all-human games (section 0).
2. Anchored, scale-safe layout and a taller side panel (findings 1-4).
3. Body font, lining figures, real names (5-7).
4. Alpha and mipmaps (8-9).
5. Palette, paper shader and ink-frame StyleBox (section 2; findings 24-27).
6. Icons, then rebuild region, army, Nations, Estates and Goods panels around them (11, 14-16).
7. Setup, choice, results and menu screens (10, 17, 20-23).

---

## Status (2026-12-23)

The field-manual look is drawn in code: `ui/ink.gd` (scratchy frames, scroll corners, finials, ribbons, laurel, washes), `ui/ink_box.gd`, the builders in `ui/fm.gd` (`heading`, `rule`, `pillar`, `plate_head`, `table`, `meter`, `dropcap`, `crested`, `caption`) and SVG icons in `ui/icons.gd`. Checked at 1600x900, a 1280x720 window and interface scale 1.25.

**Done:** 1-7, 9-13, 15, 17-23, 25, 27. A dragged card now leaves the hand and follows the pointer; a miss, Escape or right click sends it back.

**Partly done:**
- 1: the layout adapts to the size at start-up; it does not relayout if the window changes shape mid-game.
- 2: Nations, Estates and the army panel still scroll a little, more at scale 1.25.
- 8: units and most people have alpha. Wonders, landmarks, lands, `people/alchemist` and `people/partisan` keep their white boxes: the flood-fill cut ate their skies and pale cloth.
- 14: duplicate card gone, name then hex shape; no tier pips or state badges.
- 16: compact tables and rows; the shortage priority is still a drop-down.
- 24, 26: paper, menus and overlays fixed. The unexplored map, its yellow selection and the army count badges live in `map3d/` and are unchanged.

## Art sheets needed to finish the ornament

Code drawing gets the layout, rules, scratchy double frames, simple scrolls and finials. It cannot match the engraved work of the reference: knotted corner capitals, the draped centre column, crest wreaths with drapery and crown, and painted vignettes. These would need to be supplied as original art (ink, optional watercolour; do not cut from the reference plate). Transparent PNG with straight alpha is best; pure white also works for line-only sheets (white can be keyed out), not for painted ones. Draw at 2x the on-screen size.

| # | Sheet | Contains | Size | Background | Slicing |
|---|---|---|---|---|---|
| A | Frame kit | 4 corner pieces (or 1 to mirror), a horizontal and a vertical edge segment that tile, double rule | 1024x1024; corners 192x192, edges 512x48 and 48x512 | transparent | nine-patch: corners fixed, edges tiled |
| B | Column and dividers | centre column with ornate capital and foot, 3 heading-rule end finials, 2 small separators | 1024x1536; column 128x1400, finials 192x96 | transparent | column as three-patch (cap, tiling shaft, foot); finials fixed |
| C | Crest surround | crown, two laurel sprigs, two drapery swags, motto ribbon; one empty shield space | 1024x1024 | transparent | layered over the existing crests; ribbon as three-patch |
| D | Crests and leaders for Delavresse and Vask | 2 crests, 2 portraits | crests 512x512, portraits 384x440 | transparent | one file each |
| E | Vignettes | title city with smoke; field works, balloon, lowlands; victory and defeat; 3 empty states | title 2400x1000, others 1200x700, edges fading out | transparent (painted) | one file each |
| F | Card frames | land, court, intrigue, crisis, signature frames with an empty picture window, cost seal, card back | 640x920 each; seal 128x128 | transparent | whole image, fixed ratio |
| G | Icon sheet | the section 3 icons as inked watercolour objects, like the reference's resource list | 128x128 cells on a 1024 grid | transparent | by grid |
| H | Paper | seamless grain | 1024x1024 | opaque | tiled |
| I | Re-exports with alpha | 8 wonders, 5 landmarks, 16 lands, alchemist, partisan | current sizes or larger | transparent | one file each |

## When a click asks "Sure?"
One rule, so that the extra click stays rare (setting: Confirm big choices, `confirm_choices`; code: `Bits.asked`, `Bits.act` with `sure`):
- **Asks:** what spends something or can't be taken back in ONE click: sealing (online only for the last nation to seal, the others can
  unseal), build, court, restore, claim, annex, declare war, break a treaty, operations, answering an offer, declining or skipping a reward.
- **Choice popups:** a click selects, one button at the bottom confirms; a double click does both.
- **Never asks:** what can be changed until sealing (army and fleet orders, priority), selecting, opening, composing, playing a card (picking
  the card up and dropping it, or choosing its use, is already two steps), a map click that already has its own confirm (march).
A question goes away by itself after 4 seconds; a double click does not count as yes.

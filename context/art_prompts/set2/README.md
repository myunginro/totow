# Art prompts, set 2

17 pictures, needed since the interface rework (Dec 25, 2026) and the land rewrite (Dec 26). Jobs 41 to 48, 54, 57, 58, 60, 62 and 63 are made and in the game (Dec 26); **still to make: 55, 56, 61 and 64**, then the first set’s jobs below. Style, reference pictures, checks and working rules are those of [the first set](../README.md); only what differs is written here.

## Start Codex with this

```text
Read context/art_prompts/README.md for the style, rules and checks, then context/art_prompts/set2/README.md, and follow both. Make jobs 55, 61 and 64, then 56, stopping so that I can look. After those, do jobs 26 to 29 and 35 to 40 of the first set. Make no card pictures: nothing in set2/later.
```

## What is different here

- **Frames are painted over a template.** All seven cards are the same plain upright sheet; the window shape and the border colour tell the kinds apart. `templates/template-*.png` are drawn from the game's own shapes (`godot/ui/card_shape.gd`), and `templates/card-look.png` shows the cards as the game draws them today. Lines must stay exactly where they are: the game cuts the frame along them. Check by laying the result over its template.
- White backgrounds are right for the card frames and loading scene. Units, relics, buildings and the panel frame need real transparency.

## Jobs

| Job | Order | Prompt | Contents | Today | Size |
| --- | --- | --- | --- | --- | --- |
| 41 | 1 | [card-land-v2](prompts/41-card-land-v2.txt) | land card frame | The game draws a flat version | portrait 1024×1536 |
| 42 | 1 | [card-court-v2](prompts/42-card-court-v2.txt) | court card frame | The game draws a flat version | portrait 1024×1536 |
| 43 | 1 | [card-war-v2](prompts/43-card-war-v2.txt) | war card frame | The game draws a flat version | portrait 1024×1536 |
| 44 | 1 | [card-intrigue-v2](prompts/44-card-intrigue-v2.txt) | intrigue card frame | The game draws a flat version | portrait 1024×1536 |
| 46 | 1 | [card-law-v2](prompts/46-card-law-v2.txt) | law card frame | The game draws a flat version | portrait 1024×1536 |
| 47 | 1 | [card-rite-v2](prompts/47-card-rite-v2.txt) | rite card frame | The game draws a flat version | portrait 1024×1536 |
| 48 | 1 | [card-issue-v2](prompts/48-card-issue-v2.txt) | issue card frame | The game draws a flat version | portrait 1024×1536 |
| 54 | 1 | [units-common](prompts/54-units-common.txt) | 12 units and ships without a picture | They show another unit's picture | square, largest offered (2048×2048 ideal) |
| 55 | 2 | [relics](prompts/55-relics.txt) | 15 relics | No picture at all | square, largest offered (2048×2048 ideal) |
| 56 | 3 | [scene-loading](prompts/56-scene-loading.txt) | loading screen picture | New screen, only a crest and a bar so far | landscape 1536×1024 |
| 57 | 1 | [ui-frame-main-v2](prompts/57-ui-frame-main-v2.txt) | main panel frame, plainer | Corners slightly too flourishy | square 1024×1024 |
| 58 | 1 | [buildings-military](prompts/58-buildings-military.txt) | 4 military buildings | New buildings; a borrowed picture for now | square, largest offered (2048×2048 ideal) |
| 60 | 1 | [icon-j-land-deals](prompts/60-icon-j-land-deals.txt) | 16 icons: settlers, free city, Exchange, plans, card marks, deal terms | Borrowed or drawn icons | square, largest offered (2048×2048 ideal) |
| 61 | 2 | [icon-k-morale-titles](prompts/61-icon-k-morale-titles.txt) | 5 morale flags, 7 title medals, 3 award cups | One icon for all morale; titles borrow icons | square, largest offered (2048×2048 ideal) |
| 62 | 1 | [estates-nations-1](prompts/62-estates-nations-1.txt) | Industrialists and 9 nations' own estates | They show a stranger's picture | square, largest offered (2048×2048 ideal) |
| 63 | 1 | [estates-nations-2](prompts/63-estates-nations-2.txt) | the other 9 nations' own estates | They show a stranger's picture | square, largest offered (2048×2048 ideal) |
| 64 | 2 | [envoys](prompts/64-envoys.txt) | 12 diplomats | They borrow estate figures | square, largest offered (2048×2048 ideal) |

## Still open from the first set

- **Replaced by job 57:** 09, the main panel frame.
- **Replaced by set 2, don't make:** 30 to 34, the old card frames, which were all one shape.
- **Still needed:** 26 unit tiles, 27 dividers, 28 top bar, 29 map signs, 35 card back, 36 wonders (half of them show a borrowed picture), 37 to 40 scenes.
- **Dropped:** 45, the treaty card frame. Treaties are no longer cards.

## Not asked for yet

- **Card pictures:** the card list is still changing (Dec 26). Their prompts are kept in `later/` (jobs 49 to 53 and 59); check them against `godot/data/v4/core.json` before using them.
- **Pictures for each nation's own units:** more than 100, and the nations are still to be rewritten. They show a common unit's picture until then.
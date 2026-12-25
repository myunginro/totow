# Art prompts, set 2

18 new pictures, needed since the interface rework (Dec 25, 2026). Style, reference pictures, checks and working rules are those of [the first set](../README.md); only what differs is written here.

## Start Codex with this

```text
Read context/art_prompts/README.md for the style, rules and checks, then context/art_prompts/set2/README.md, and follow both. Make job 41 only, show it to me at full size and 150 pixels wide, and stop until I approve it. Then do the remaining jobs of set 2 in order, stopping after each order group so that I can look.
```

## What is different here

- **Frames are painted over a template.** All eight cards are the same plain upright sheet; the window shape and the border colour tell the kinds apart. `templates/template-*.png` are drawn from the game's own shapes (`godot/ui/card_shape.gd`), and `templates/card-look.png` shows the cards as the game draws them today. Lines must stay exactly where they are: the game cuts the frame along them. Check by laying the result over its template.
- **Card pictures fill their cell** to the edges, with white gutters between. Keep the subject in the middle: windows are arched, gabled, eight-sided or oval.
- White backgrounds are right for the card frames, card pictures and loading scene. Units, relics, buildings and the panel frame need real transparency.

## Jobs

| Job | Order | Prompt | Contents | Today | Size |
| --- | --- | --- | --- | --- | --- |
| 41 | 1 | [card-land-v2](prompts/41-card-land-v2.txt) | land card frame | The game draws a flat version | portrait 1024×1536 |
| 42 | 1 | [card-court-v2](prompts/42-card-court-v2.txt) | court card frame | The game draws a flat version | portrait 1024×1536 |
| 43 | 1 | [card-war-v2](prompts/43-card-war-v2.txt) | war card frame | The game draws a flat version | portrait 1024×1536 |
| 44 | 1 | [card-intrigue-v2](prompts/44-card-intrigue-v2.txt) | intrigue card frame | The game draws a flat version | portrait 1024×1536 |
| 45 | 1 | [card-treaty-v2](prompts/45-card-treaty-v2.txt) | treaty card frame | The game draws a flat version | portrait 1024×1536 |
| 46 | 1 | [card-law-v2](prompts/46-card-law-v2.txt) | law card frame | The game draws a flat version | portrait 1024×1536 |
| 47 | 1 | [card-rite-v2](prompts/47-card-rite-v2.txt) | rite card frame | The game draws a flat version | portrait 1024×1536 |
| 48 | 1 | [card-issue-v2](prompts/48-card-issue-v2.txt) | issue card frame | The game draws a flat version | portrait 1024×1536 |
| 49 | 1 | [cards-intrigue-war](prompts/49-cards-intrigue-war.txt) | 12 intrigue and war card pictures | All played cards share four stand-in pictures | landscape 1536×1024 |
| 50 | 1 | [cards-decrees](prompts/50-cards-decrees.txt) | 14 decree card pictures | All played cards share four stand-in pictures | landscape 1536×1024 |
| 51 | 1 | [cards-laws-exploration](prompts/51-cards-laws-exploration.txt) | 16 law and exploration card pictures | All played cards share four stand-in pictures | landscape 1536×1024 |
| 52 | 1 | [cards-trade-issues-treaties](prompts/52-cards-trade-issues-treaties.txt) | 15 trade, issue and treaty card pictures | Trade shares the four stand-ins; treaties have one drawn stand-in; issues borrow old event pictures | landscape 1536×1024 |
| 53 | 2 | [cards-rites](prompts/53-cards-rites.txt) | 12 rite card pictures, one for each circle | No picture of their own | landscape 1536×1024 |
| 54 | 1 | [units-common](prompts/54-units-common.txt) | 12 units and ships without a picture | They show another unit's picture | square, largest offered (2048×2048 ideal) |
| 55 | 2 | [relics](prompts/55-relics.txt) | 10 relics | No picture at all | square, largest offered (2048×2048 ideal) |
| 56 | 3 | [scene-loading](prompts/56-scene-loading.txt) | loading screen picture | New screen, only a crest and a bar so far | landscape 1536×1024 |
| 57 | 1 | [ui-frame-main-v2](prompts/57-ui-frame-main-v2.txt) | main panel frame, plainer | Corners slightly too flourishy | square 1024×1024 |
| 58 | 1 | [buildings-military](prompts/58-buildings-military.txt) | 4 military buildings | New buildings; a borrowed picture for now | square, largest offered (2048×2048 ideal) |

## Still open from the first set

- **Replaced by job 57:** 09, the main panel frame.
- **Replaced by set 2, don't make:** 30 to 34, the old card frames, which were all one shape.
- **Still needed:** 26 unit tiles, 27 dividers, 28 top bar, 29 map signs, 35 card back, 36 wonders (half of them show a borrowed picture), 37 to 40 scenes.

## Not asked for yet

- **Pictures for each nation's own units:** more than 100, and the nations are still to be rewritten. They show a common unit's picture until then.
- Card names and effects may still change. Each picture shows a plain subject, so a renamed card can usually keep its picture and a cut one only costs a cell.

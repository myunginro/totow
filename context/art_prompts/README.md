# Art prompts for Twilight of the Old World

40 pictures to make: icons, buildings, interface pieces, portraits, crests and scenes. Each file in `prompts/` holds one complete prompt, with the pictures to load first and the name to save under. Paths are relative to the project's main folder.

Why each picture is needed, and where it appears: [icon_audit.md](../docs/icon_audit.md) (illustrated version: https://claude.ai/artifact/L4ewKiSFyTJzXSR5NxSKyW, private to its owner).

**Set 2** (Dec 25: card frames, card pictures, units, relics, a plainer panel frame, military buildings): [set2/README.md](set2/README.md). It replaces jobs 09 and 30 to 34 below.

## Start Codex with this

```text
Read context/art_prompts/README.md and follow it. Make job 01 only, show it to me at full size and at small size, and stop until I approve it. After that, do the remaining jobs in order, stopping after each order group so that I can look.
```

## Reference pictures

The first two decide the style. Where another picture disagrees with them, they win.

| Picture | Use it for |
| --- | --- |
| [main_calden_plate.png](../reference/main_calden_plate.png) | **Main reference.** Line, washes, colour, frames, corners, resource icons, city view |
| [main_resource_bar.png](../reference/main_resource_bar.png) | **Main reference.** How simple icons and strips should be |
| [0b4c8f1e](../reference/0b4c8f1e-image.png) | Earlier Calden plate |
| [2d139d15](../reference/2d139d15-image.png), [09194eb4](../reference/09194eb4-image.png) | Army plates in colour and in ink: card frames, banner, small map |
| [c98eb9a7](../reference/c98eb9a7-image.png) | Older buildings. Subjects only: too densely hatched, too bright, and it has a modern radio dish |
| [fd0a0f36](../reference/fd0a0f36-image.png), [9829ddae](../reference/9829ddae-image.png), [c4bc6778](../reference/c4bc6778-image.png) | Older landscapes, actions and events |
| [f92b59a5](../reference/f92b59a5-image.png), [c241e2c2](../reference/c241e2c2-image.png) | Older wonders and landmarks |
| [5eda82aa](../reference/5eda82aa-image.png), [d94d5816](../reference/d94d5816-image.png) | The 16 crests and 16 leaders in the game: new ones must match |
| [0013115a](../reference/0013115a-image.png), [d0f66f29](../reference/d0f66f29-image.png) | Estate figures and people in the game |
| [72882ff2](../reference/72882ff2-image.png), [32cf955f](../reference/32cf955f-image.png), [eeed2a39](../reference/eeed2a39-image.png) | Units and ships in the game |
| [icons already in the game](../../godot/ui/fm/) (`i_*.png`) | Meanings only; the new sheets replace them |

## Style in short

- Dark, slightly uneven ink line and thin watercolour, as on the Calden plate. Light from the top left. White or clear ground, never beige paper.
- The smaller it is shown, the simpler and bolder it is drawn: marks, then icons, then buildings, then scenes.
- Muted colours, one or two per icon. Violet means magic and nothing else.
- Icons are objects, not little pictures. No words, letters or numbers in any picture.

| Ink | Ochre | Straw | Brick red | Slate blue | Sky | Olive | Sepia | Smoke | Violet |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| #1c1a19 | #c8972f | #e2c272 | #b4453a | #3f5f86 | #b7c7d8 | #6e7d45 | #8a6648 | #8c929c | #72589a |

## Rules for making them

1. Use the built-in image tool. One job is one picture: a sheet of 16 icons is made in **one call**, not 16, because drawing them together keeps them alike.
2. Load the listed reference pictures with `view_image` first, then use everything below the PROMPT line as written.
3. Job 01 sets the hand for all icons: `icon-a-counters-v2.png` is the one to match, not the first try, which is too cartoony. What to remake and why: [REVIEW.md](REVIEW.md).
4. Copy the result to `context/art_out/` under the given name. For a new try, add `-v2`, `-v3`; never overwrite.
5. Keep the original pixels: don't slice, shrink, sharpen or repaint in code.
6. Change nothing else in the project, and commit nothing.

## Check each picture before showing it

- Right number of things, in the listed order, with the right cells empty. Nothing crosses into a neighbouring cell.
- The background is truly transparent (check the alpha channel) or pure white, not a painted checkerboard. `ui-washes` should be on white.
- Icon sheets: shrink a copy so each cell is 20 pixels (12 to 16 for marks). Every icon must still be recognisable and different from its neighbours.
- No letters, numbers, signatures or real-world flags or religious signs.
- Frames, buttons and bars: straight, level, plain sides, and empty where the prompt says empty. States of one piece have the same size.
- One or two bad cells: ask for an edit that changes only those cells. More than that: make the sheet again.

## Jobs

Order 1 comes first: the icons used everywhere and the roughest-looking interface pieces.

| Job | Order | Prompt | Contents | Size |
| --- | --- | --- | --- | --- |
| 01 | 1 | [icon-a-counters](prompts/01-icon-a-counters.txt) | 16 icons, audit codes A1 to A16 | square, largest offered (2048×2048 ideal) |
| 02 | 1 | [icon-b-marks](prompts/02-icon-b-marks.txt) | 12 icons, audit codes B1 to B12 | square, largest offered (2048×2048 ideal) |
| 03 | 1 | [icon-c-card-actions](prompts/03-icon-c-card-actions.txt) | 8 icons, audit codes C1 to C8 | square, largest offered (2048×2048 ideal) |
| 04 | 1 | [ui-washes](prompts/04-ui-washes.txt) | colour washes behind headings and buttons | square, largest offered |
| 05 | 1 | [ui-seals](prompts/05-ui-seals.txt) | wax seals | landscape 1536×1024 |
| 06 | 1 | [ui-bars](prompts/06-ui-bars.txt) | progress bars | landscape 1536×1024 |
| 07 | 1 | [ui-controls](prompts/07-ui-controls.txt) | people markers and small controls | square, largest offered |
| 08 | 1 | [ui-buttons](prompts/08-ui-buttons.txt) | buttons | landscape 1536×1024 |
| 09 | 1 | [ui-frame-main](prompts/09-ui-frame-main.txt) | main panel frame | square 1024×1024 |
| 10 | 1 | [ui-frame-light](prompts/10-ui-frame-light.txt) | light inner frame | square 1024×1024 |
| 11 | 1 | [ui-plates](prompts/11-ui-plates.txt) | icon button plates | square 1024×1024 |
| 12 | 2 | [icon-d-orders](prompts/12-icon-d-orders.txt) | 9 icons, audit codes D1 to D9 | square, largest offered (2048×2048 ideal) |
| 13 | 2 | [icon-e-battle-numbers](prompts/13-icon-e-battle-numbers.txt) | 12 icons, audit codes E1 to E12 | square, largest offered (2048×2048 ideal) |
| 14 | 2 | [icon-f-unit-kinds](prompts/14-icon-f-unit-kinds.txt) | 8 icons, audit codes F1 to F8 | square, largest offered (2048×2048 ideal) |
| 15 | 2 | [icon-g-nations](prompts/15-icon-g-nations.txt) | 16 icons, audit codes G1 to G16 | square, largest offered (2048×2048 ideal) |
| 16 | 2 | [icon-h-menus-map](prompts/16-icon-h-menus-map.txt) | 16 icons, audit codes H1 to H16 | square, largest offered (2048×2048 ideal) |
| 17 | 2 | [icon-i-places](prompts/17-icon-i-places.txt) | 16 icons, audit codes I1 to I16 | square, largest offered (2048×2048 ideal) |
| 18 | 2 | [buildings-1](prompts/18-buildings-1.txt) | 16 developments, in the order of `developments.json` | square, largest offered (2048×2048 ideal) |
| 19 | 2 | [buildings-2](prompts/19-buildings-2.txt) | 16 developments, in the order of `developments.json` | square, largest offered (2048×2048 ideal) |
| 20 | 2 | [generals](prompts/20-generals.txt) | 8 general types | square, largest offered (2048×2048 ideal) |
| 21 | 2 | [crest-delavresse](prompts/21-crest-delavresse.txt) | missing nation crest | square 1024×1024 |
| 22 | 2 | [crest-vask](prompts/22-crest-vask.txt) | missing nation crest | square 1024×1024 |
| 23 | 2 | [leader-delavresse](prompts/23-leader-delavresse.txt) | missing nation leader | square 1024×1024 |
| 24 | 2 | [leader-vask](prompts/24-leader-vask.txt) | missing nation leader | square 1024×1024 |
| 25 | 2 | [ui-slips](prompts/25-ui-slips.txt) | alert slips | landscape 1536×1024 |
| 26 | 2 | [ui-unit-tiles](prompts/26-ui-unit-tiles.txt) | unit tiles | square 1024×1024 |
| 27 | 2 | [ui-dividers](prompts/27-ui-dividers.txt) | dividers and heading ends | landscape 1536×1024 |
| 28 | 2 | [ui-top-bar](prompts/28-ui-top-bar.txt) | top bar | landscape 1536×1024 |
| 29 | 2 | [ui-map-signs](prompts/29-ui-map-signs.txt) | map signs | landscape 1536×1024 |
| 30 | 2 | [card-land](prompts/30-card-land.txt) | land card frame | portrait 1024×1536 |
| 31 | 2 | [card-court](prompts/31-card-court.txt) | court card frame | portrait 1024×1536 |
| 32 | 2 | [card-war](prompts/32-card-war.txt) | war card frame | portrait 1024×1536 |
| 33 | 2 | [card-intrigue](prompts/33-card-intrigue.txt) | intrigue card frame | portrait 1024×1536 |
| 34 | 2 | [card-issue](prompts/34-card-issue.txt) | crisis card frame | portrait 1024×1536 |
| 35 | 2 | [card-back](prompts/35-card-back.txt) | card back | portrait 1024×1536 |
| 36 | 3 | [wonders](prompts/36-wonders.txt) | 10 wonders | square, largest offered (2048×2048 ideal) |
| 37 | 3 | [scene-title](prompts/37-scene-title.txt) | title picture | landscape, widest offered |
| 38 | 3 | [scene-empty-log](prompts/38-scene-empty-log.txt) | picture for the empty message log | landscape 1536×1024 |
| 39 | 3 | [scene-victory](prompts/39-scene-victory.txt) | victory picture | landscape 1536×1024 |
| 40 | 3 | [scene-defeat](prompts/40-scene-defeat.txt) | defeat picture | landscape 1536×1024 |

Sizes are what to ask for; the tool may return something close. Keep the shape (square, wide or tall) right.

## After that

Leave the sheets in `context/art_out/`. Cutting them up, fitting frames and putting them in the game is a separate step.

Not included yet: relics, pictures for each magic circle, and a painting for each court card, because that content is still changing. The buildings may change too; a renamed or cut one only costs a cell.

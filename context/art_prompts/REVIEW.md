# Review of the first pictures (Dec 25)

11 of the 40 jobs are done: 01 to 11, the whole first order group. Judged against [main_resource_bar.png](../reference/main_resource_bar.png) and [main_calden_plate.png](../reference/main_calden_plate.png), at full size and at 14 to 48 pixels.

What makes a picture too cartoony here: one thick, even black contour; shiny highlights; bright, solid colour; a pale sticker edge; puffy shapes. The first prompts asked for the thick line and the pale edge. They have been changed.

## Too cartoony: remake

| File | What is wrong |
| --- | --- |
| `icon-a-counters` (first try) | The whole sheet. Worst: gem, coins, crown, seal, the two people. **Use `-v2`** |
| `icon-b-marks` | The whole sheet looks like stickers. Worst: fire, bowl, padlock, warning triangle, chain. The meanings and shapes are right, so keep them |
| `icon-c-card-actions` | Same thick contour as the first counters. Worst: basket, drum, hammer and bricks, wagon. The compass, flag and paper with quill are closest to right. The violet circle has no ink line at all and doesn't belong with the rest |
| `ui-controls-v2` | Red and yellow glow round the people and the slider knob |
| `ui-controls-v3` | Toy-soldier people; bright green and red plus, minus and cross |

## A little cartoony: usable, better with one more try

| File | What is wrong |
| --- | --- |
| `ui-seals`, `-v2`, `-v3` | Glossy white highlights and strong red. The first try has the best uneven rim |
| `ui-plates-v3` | Heavy round frame like a phone app icon, and a bright red badge |

## Good

| File | Note |
| --- | --- |
| `icon-a-counters-v2` | The right hand: broken line, hatching, dusty colour. Slightly pale at 20 pixels, so the ink could be a touch darker. The soldier and the agent are the least clear at that size |
| `ui-bars` | Matches the resource bar well |
| `ui-buttons` | Matches well. "Off" and "normal" are close to each other |
| `ui-frame-main` | Good. The coloured leaves are a little busy for a frame used everywhere; plain ink would be calmer |
| `ui-frame-light-v2` | Good and quiet |
| `ui-plates` | Good, ornate like the main frame. The badge sits on the fourth plate: take the separate badge from `-v2` |
| `ui-washes-v3` | Good, grey as asked |
| `ui-controls` (first try) | The best drawn, but it has a frame and grid lines that must go, and the "i" is a letter |

## Technical faults

- No transparency (white background): `ui-seals-v4`, `ui-controls-v3`, `ui-frame-light-v3`, `ui-plates-v3`. For `ui-washes` white is right.

## To do next in Codex

1. Remake jobs 02 and 03 as `-v2` from the new prompts, with `icon-a-counters-v2.png` as the reference.
2. Remake job 07 as `-v4`: edit the first try, removing only the frame and the grid lines.
3. Optional: job 05 as `-v5`, duller red and no white highlights.
4. Then go on with job 12.

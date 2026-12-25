# Icon and interface art audit

Dec 24, 2026. Aim: less text, more icons, numbers and bars, without more icons than a player can remember.

113 icons: 74 new, 23 to redraw, 16 to keep. The game has 56 today (25 painted `ui/fm/i_*.png`, 31 drawn in `ui/icons.gd`).

## Rules

- Sheet A counters never carry a word. Actions, orders and dealings: icon and one word. Longer text goes in the tooltip.
- States are marks (sheet B) on the corner of another icon, not new icons.
- One icon, one meaning, everywhere.
- Numbers as 9/11; bars when the limit matters; at most five icon-and-number pairs in a row.
- Words stay for names, unusual card rules and anything that can't be undone.

## Icon sheets

PNG, transparent, a grid of 4 by 4 equal cells read left to right, unused cells empty. Style of `i_gold`, `i_grain`, `i_fuel` with a thicker outline (about 4% of the width). Readable at 20 px, marks at 14 px.


### A. Counters

Always beside a number, never a word. These 16 are the only icons a player must learn by heart.

| # | Icon | Status | Picture | Used for |
| --- | --- | --- | --- | --- |
| A1 | Gold | keep `i_gold` | Coin and stack | Top bar, prices, yields |
| A2 | Works | keep `i_works` | Gear. Labour only, nothing else | Top bar, prices, projects |
| A3 | Grain | keep `i_grain` | Three ears. Also what armies eat | Top bar, food, army cards |
| A4 | Materiel | redraw `i_steel` | Three stacked ingots, darker edge. Today it is a grey smudge at small size | Top bar, prices |
| A5 | Luxuries | keep `i_lux` | Cut gem | Top bar, prices |
| A6 | Fuel | redraw `i_fuel` | Coal with one glowing ember, so it is not just a black blob | Top bar, running costs |
| A7 | People | new | Two civilians, flat cap and headscarf. Must not look like a soldier | Top bar (missing today), territories, growth |
| A8 | Energy | keep `i_energy` | Red wax seal | Card costs, energy counter |
| A9 | Points | keep `i_vp` | Crown. Points only, not the Capital | Top bar, score |
| A10 | Renown | keep `i_renown` | Laurel wreath | Top bar, nations |
| A11 | Veil | redraw `m_veil` | Torn violet curtain without the eye, so it is not mistaken for Sight | Wonders menu, rites |
| A12 | Round | redraw `i_timer` | Hourglass with a thicker frame | Round, timers, time left |
| A13 | Soldiers | redraw `s_men` | Helmeted soldier, head and shoulders | Unit counts, Units menu |
| A14 | Card | new | One card, face up | “Draw a card”, rewards |
| A15 | Favour | new | Ribbon rosette | Estates |
| A16 | Agent | redraw `m_spy` | Hat and shadowed face, painted | Intrigue |

### B. Marks

Small badges on the corner of another icon. They say what state it is in, so one mark replaces many separate icons.

| # | Icon | Status | Picture | Used for |
| --- | --- | --- | --- | --- |
| B1 | Growing | new | Green arrow up | Any count |
| B2 | Falling | new | Red arrow down | Any count |
| B3 | Short | new | Red triangle with a mark | Any good running out |
| B4 | Idle | new | Cold chimney, struck through | Buildings, units without fuel |
| B5 | Locked | new | Padlock | Any action not possible now |
| B6 | Being built | new | Scaffolding | Projects |
| B7 | Occupied | new | Foreign flag and a cross | Territories |
| B8 | Besieged | new | Tower ringed by strokes | Territories |
| B9 | Restless | redraw `s_unrest` | Flame. Unrest only; today it also means Issues, estates and battles | Territories, estates |
| B10 | Hungry | new | Empty bowl | People, armies |
| B11 | Cut off | new | Broken chain | Routes, regions, supply |
| B12 | Secret | new | Closed, sealed letter | Treaties, offers |

### C. Card actions

Large icon with its one-word name beneath. The long explanation moves to the tooltip.

| # | Icon | Status | Picture | Used for |
| --- | --- | --- | --- | --- |
| C1 | Levy | new | Full harvest basket (today: the Works gear) | Region cards |
| C2 | Muster | new | Drum and sticks | Region cards |
| C3 | Expand | new | Flag planted in open ground (today: the army boot) | Region cards |
| C4 | Develop | new | Hammer over brickwork (today: the mountain) | Region cards |
| C5 | Voyage | new | Compass | Region cards, Discovery points |
| C6 | Caravan | new | Covered wagon | Region cards, trade routes |
| C7 | Resolve | new | Petition with a tick | Issue cards |
| C8 | Rite | new | Chalk circle within a circle, no real-world religious sign | Rite cards |

### D. Army and fleet orders

A row of icon buttons on the army panel, one word each, the chosen one filled in. March uses the boot from E.

| # | Icon | Status | Picture | Used for |
| --- | --- | --- | --- | --- |
| D1 | Hold | new | Planted shield | Army orders |
| D2 | Dig in | redraw `s_dug` | Spade and earth. Also the entrenched level | Army orders, army card |
| D3 | Storm | new | Ladder on a wall | Army orders |
| D4 | Raze | new | Broken house | Army orders |
| D5 | Burn | new | Lit torch | Army orders |
| D6 | Embark | new | Boat with an arrow | Army orders |
| D7 | Patrol | new | Anchor in a circling arrow | Fleet orders |
| D8 | Escort | new | Two ships together | Fleet orders |
| D9 | Raid | new | Black flag | Fleet orders |

### E. Battle numbers

On unit, army and fleet cards, beside a bar.

| # | Icon | Status | Picture | Used for |
| --- | --- | --- | --- | --- |
| E1 | Strength | redraw `i_str` | One upright sword, thicker blade. Crossed swords are kept for war | Army and unit cards |
| E2 | Move | keep `i_move` | The brown boot. Drop the second, green one | Army and unit cards, March |
| E3 | Sight | redraw `s_sight` | Open eye, painted | Army and unit cards |
| E4 | Siege | redraw `s_siege` | Breached wall | Army cards |
| E5 | Frontage | redraw `s_width` | Three hexes side by side, not squares | Army cards, march plate |
| E6 | Morale | keep `i_morale` | Red banner. Morale only; today also “resolve” | Army cards |
| E7 | Edge | new | Gold chevron | “+1 edge” everywhere |
| E8 | Walls | new | Town wall | Territories, sieges |
| E9 | Guns | keep `i_artillery` | The painted cannon. Drop the line version | Ship cards, artillery |
| E10 | Hull | redraw `s_hull` | Riveted ship’s plate, so it is not read as Hold | Ship cards |
| E11 | Carries | redraw `s_carry` | Crate on a hook | Ship cards |
| E12 | Ship | keep `i_ship` | Sailing ship. Also speed at sea | Fleets, Harbour |

### F. Unit kinds

The medal on a unit card. Kept short on purpose, since the unit list will change.

| # | Icon | Status | Picture | Used for |
| --- | --- | --- | --- | --- |
| F1 | Infantry | redraw `i_infantry` | One soldier with a rifle, not three stick figures | Unit cards |
| F2 | Militia | new | Man with a pitchfork | Unit cards |
| F3 | Cavalry | keep `i_cavalry` | Horse. Pasture gets its own icon | Unit cards |
| F4 | Engine | keep `i_landship` | Landship | Unit cards |
| F5 | Engineer | new | Hard hat and tools (today: the Works gear) | Unit cards |
| F6 | Mage | keep `i_mages` | Candle | Unit cards |
| F7 | Marine | new | Anchor | Unit cards |
| F8 | Ironclad | new | Low steel warship with one funnel | Ship cards |

### G. Dealing with nations

Icon with one word. Used on nation rows, offers, treaties and in the log.

| # | Icon | Status | Picture | Used for |
| --- | --- | --- | --- | --- |
| G1 | War | redraw `m_war` | Crossed swords, the only place they appear | Nations, alerts |
| G2 | Peace | keep `i_peace` | Olive branch | Nations, offers |
| G3 | Alliance | redraw `m_ally` | Two linked rings, thicker | Nations |
| G4 | Trade pact | new | Handshake | Treaties |
| G5 | Non-aggression | new | Sword in its sheath | Treaties |
| G6 | Embargo | new | Struck-out crate | Treaties, laws |
| G7 | Offer | new | Open scroll | Offers waiting or sent |
| G8 | Honours | new | Medal | Peace terms, score |
| G9 | Land | new | Piece of map with borders | Ceding, Realm points, territory count |
| G10 | Dossier | new | Folder | Spy operations |
| G11 | Steal | new | Purse with an arrow | Spy operations |
| G12 | Sabotage | new | Bomb with a lit fuse | Spy operations |
| G13 | Incite | new | Speaking trumpet | Spy operations |
| G14 | Sweep | new | Broom | Spy operations |
| G15 | Broken word | new | Cracked wax seal | Treaty broken, Issue |
| G16 | Debt | new | Red bill | Issue, score, alerts |

### H. Menus and map

Menu buttons keep their caption; the rest are map tools and signs.

| # | Icon | Status | Picture | Used for |
| --- | --- | --- | --- | --- |
| H1 | Goods | redraw `m_goods` | Open crate of goods | Menu |
| H2 | Nations | redraw `m_nations` | Globe and flag. Offers and missing crests stop borrowing it | Menu |
| H3 | Estates | redraw `m_estates` | Three busts; today they blur together | Menu |
| H4 | Wonders | new | Ruined temple (today: the Veil curtain) | Menu, map, score |
| H5 | Score | redraw `m_score` | Winner’s steps | Menu |
| H6 | Log | redraw `m_log` | Quill and book. Stops being the stand-in for “Play” | Menu |
| H7 | Alerts | new | Hand bell | Alerts |
| H8 | Fog | redraw `m_fog` | Cloud | Map tool |
| H9 | Hex grid | new | Joined hexes (today: the mountain) | Map tool |
| H10 | Show on map | new | Map pin | “Map”, “Show”, “Choose a site” |
| H11 | Railway | new | Engine head-on on rails (today: a road) | Awards, running costs |
| H12 | Trade route | new | Two towns joined by a line | Route slots, Commerce |
| H13 | Old kingdom | new | Old keep with a pennant | Kingdom rows, map |
| H14 | House | new | Small house, for room to live in | “+2 room”, building slots |
| H15 | Options | new | Three sliders. Not a gear, which is Works | Settings |
| H16 | Upgrade | new | Star with a plus | Improved cards, rewards |

### I. Places

One small picture per kind of territory, with its name. Today they borrow: a horse for Pasture, a crown for the Capital, a candle for the Cathedral Town.

| # | Icon | Status | Picture | Used for |
| --- | --- | --- | --- | --- |
| I1 | Capital | new | Domed palace |  |
| I2 | Farmland | new | Furrows and a barn |  |
| I3 | Pasture | new | Sheep behind a fence |  |
| I4 | Mine | new | Pit mouth |  |
| I5 | Forest | new | Two firs |  |
| I6 | Plantation | new | Palm |  |
| I7 | Mill Town | new | Mill and water wheel |  |
| I8 | Foundry | new | Works with a tall chimney |  |
| I9 | Market Town | keep `m_bazaar` | Striped stall. Already drawn, unused |  |
| I10 | Harbour | new | Lighthouse and waves |  |
| I11 | Garrison Town | new | Gatehouse |  |
| I12 | University Town | new | Scholar’s cap |  |
| I13 | Cathedral Town | new | Church with a spire |  |
| I14 | Wilds | new | Rough grass |  |
| I15 | Magic circle | new | Standing stones |  |
| I16 | Rift | new | Violet crack |  |

The 32 developments have two sheets of their own. Image prompts for everything here: [art_prompts](../art_prompts/README.md).

## Interface art

| Order | Piece | Now | Art to make | Size (px) |
| --- | --- | --- | --- | --- |
| 1 | Washes behind headings and buttons | Built from overlapping polygons, so hard facets show, worst on the boxes when you drag a card | 6 watercolour blots and 3 long brush strokes, grey; the game tints them | 1024×512 |
| 1 | Wax seals | A many-sided polygon with thin rings | Seal full, spent, and too costly; small cost seal for cards; stamp for “Seal orders” | 512×512 |
| 1 | Bars | Four different kinds: washed bar, dark bar, boxes and dots | One ink trough with end caps, one tinted fill, one notch | 1024×96, sliced |
| 1 | People pips | Plain black dots | Tiny person: living here, empty room, arriving, leaving | 4 at 128×128 |
| 1 | Buttons | One thin wobbly box for everything, so nothing looks more pressable than a text field | Paper tag: normal, under the pointer, pressed, off; plus a red main button and a blue chosen one | 6 at 512×160, sliced |
| 1 | Panel frame and corners | Jittered lines with small looping corners; every box has the same weight | Engraved corner, tiling edge, and a lighter set for inner boxes | 2 at 768×768, sliced |
| 1 | Icon buttons and menu tabs | Plain squares touching each other | Round-cornered plate: normal, chosen, off, with a spot for a count | 4 at 256×256 |
| 2 | Card frames | Lines drawn in code; land, court and war look alike apart from a tint | Land, court, intrigue, Issue and law or war frames, and a card back | 6 at 640×920 |
| 2 | Alert slips | Plain boxes; urgent differs only by text colour | Torn slip in three weights: urgent, notice, news | 3 at 768×128 |
| 2 | General portraits | Flat cartoon head, out of place beside the painted units | 8 painted heads, one per general type, and an oval frame | 8 at 384×440 |
| 2 | Unit tiles | Thin square with the word “idle” printed over it | Tile frame, count badge, faded state | 3 at 256×256 |
| 2 | Headings and dividers | Doubled lines with circles; up to 8 full-width headings in one panel | One divider and one heading end piece | 1024×64 |
| 2 | Top bar | Flat box with dotted dividers | One header strip with a crest mount and a slot per counter | 1600×128, sliced |
| 2 | Small controls | Thin tick box, slider, arrows, plus and minus, scrollbar and close | One matched set | 12 at 128×128 |
| 2 | Map signs | Star, flags, battle ring and move plate drawn in code | Capital star, battle, siege, landing, target pin, move plate | 6 at 256×256 |
| 2 | Missing crests and leaders | Delavresse and Vask show the menu globe | 2 crests, 2 leaders | 512×512, 384×440 |
| 3 | Scene pictures | White box around the letters picture in Log; square title picture | Title city with soft edges; empty Log; victory; defeat | 2400×1000, 1200×700 |

## Screens

Words when opened in round 1, scrolled parts included, tooltips not; in-game panels include about 34 words of the main screen.

| Screen | Words | Now | Becomes |
| --- | --- | --- | --- |
| Choose a nation | 304 | Paragraph, 9 captioned units, bulleted strengths | Crest, one motto line, 3 strengths and 3 weaknesses as icon and few words, unit pictures with names on hover. History stays behind its button |
| Estates | 269 | 8 lines of prose for each of 5 estates | One row each: portrait, 5 favour marks, like and hate as icons, objective bar, 3 reward icons. Patronage and penalty on hover |
| Card picked | 199 | Sentence of yields, then buttons saying “1 Energy”, then the whole region again | Yield icons, 4 icon buttons with a cost seal, region below only on request |
| Nations | 191 | “at peace · 3 points · Renown 3”, 10 worded steppers, reasons written beside buttons | Row: crest, relation icon, points, Renown. Offer as two trays you click goods into. Reasons on hover with a padlock |
| Region | 182 | “Capital · +1 Grain, 5 Works…”, “9 of 11”, sentence per building | Place icon and name, people bar with 9/11, yield icons, building tiles with staff pips and a mark |
| Wonders | 166 | Five headed sections, mostly saying “none yet” | Veil bar, then one row of slots; unfound ones are dim. Kingdom actions as icons with prices |
| Goods | 139 | Every source on its own line, then sentences on food and labour | Table: good, stock, change, then small source chips. Food as one bar: made, eaten by people, eaten by armies |
| Army | 103 | Icon, word, number and bar for 8 stats | Icon, number, bar. Two columns; the word appears on hover |
| Developments | 100 | “1 Energy · 4 Materiel · Project: 3 of 4 Works now, the rest later” | Cost seal, price icons, Works bar with 3 of 4 filled, effect as icon and number |
| Score | 97 | Already bars; 15 worded sources | Source icons as row heads, same bars |
| Alerts | 97 | Title plus a sentence or two of advice | Icon, mark, number and 2 to 3 words. Advice on hover |

Main screen: add People to the top bar, take Energy out (the seal shows it), drop "Vol. I · The Nations", show the round as an hourglass and 1/14, use the body font's numerals on the seal and piles.

## Icons that mean too much

| Icon | Used today for | Keep it for |
| --- | --- | --- |
| Gear (Works) | the good, the Levy action, “building idle”, “building finished”, engineers | Works only |
| Flame | unrest, any Issue, rebellious estates, battles on the map | Unrest only |
| Mountain | the Develop action, the hex-grid tool, choosing settlers’ land | Retired; three new icons |
| Quill and book | the Log, and any action without an icon | Log only |
| Globe | Nations, a waiting offer, missing crests | Nations only |
| Crown | points, the Capital, “wonder can be restored” | Points only |
| Curtain with eye | the Veil, the Wonders menu, rites | The Veil only |
| Three soldiers | Units menu, Muster, armies without orders, battles won or lost | Infantry only |
| Red flag | morale, and resolving an Issue | Morale only |
| Boot | army movement, and settling land | Movement only |

Drawn twice: boot, crossed swords, eye, linked rings, cloud, cannon, grain.

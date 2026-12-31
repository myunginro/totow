# Roadmap

## Order of work

Agreed Dec 24.

| Step | Goal |
| --- | --- |
| **1. Shortages and alerts** | Running costs in any good, the player picks what runs, alerts each turn (built Dec 24) |
| **2. Reactive interface** | Cards, buttons, popups and placeholder sounds ([ui_feel.md](ui_feel.md)), then the map (in work) |
| **3. Multiplayer** | The host runs the game ([multiplayer.md](multiplayer.md)), before many nation mechanics (stages 1-3 built Dec 24; next a test on two computers) |
| **4. Nations feel distinct** | Rewrite the proposal for v4, then four nations, then the rest |
| **5. Steam** | Steam connections, invites, builds, then a test with friends |

Cards, buildings and units are not final: no fine-tuning of single ones yet.

## By area

### Rulebook v4 (landed Dec 24, uncommitted)
- [x] Every rules module rewritten for v4: `core/v4/*`, data in `data/v4/*` ([v4_build.md](v4_build.md))
- [x] Computer players rewritten (`ai/brain.gd`, `cpu.gd`, `field.gd`, `data/v4/ai.json`)
- [x] First CPU game (6 seats, seed 6000, Dec 24): 14 rounds, no script errors, 7 of 450 orders failed
- [x] Computers plan a whole round together and use Markets (`ai/plan.gd`, `ai/shop.gd`); measured on 4 worlds (see implementation_audit.md)
- [x] Second pass (Dec 24): people, food, labour, projects, Fuel, sieges that starve, multi-unit Musters, Burn (`core/v4/people.gd`)
- [x] Running costs in any good for buildings and units; the player picks what runs in a shortage, territory by territory (`core/v4/supply.gd`, Dec 24)
- [x] Alerts and a check before sealing (`ui/alerts.gd`, Dec 24)
- [x] Military buildings open cavalry, guns, guards and specialists, and engines to a region; the offer is 4, one military (Dec 25)
- [ ] Check balance of military buildings (rarity, price, computers' `arms*` weights)
- [ ] News alerts read log wording; give them structured events instead
- [ ] Fuel piles up (35 a nation at the end). Decided Dec 24: no new Fuel system; the user is rebalancing buildings so that some need goods at Upkeep (factories, trains and so on). Cards, buildings and units are not final, so hold off tuning them
- [x] Four CPU games under the population rules (Dec 24; see implementation_audit.md)
- [x] The first 2 people of a territory live off the land; computers farm when hungry and soak up spare Works; sim reports on people (Dec 24)
- [x] Third pass (Dec 25): open war, Claims, supply distance, yes/no deals, causes, reputation, intrigue cards, region morale and ties, titles, Energy costs 0-3 and the cards that bend it, in the rules, the screens and the computers
- [ ] Choosing 1 of 2 plans at setup
- [x] Grievances fade after 6 rounds (`grievance_rounds`, Dec 26)
- [ ] Watch the target of 18: reached in round 12 and 13 in two of four games
- [x] Computers plan in the background while people plan (`core/plan_ahead.gd`), and sight and the map's redraw after a round are several times faster (Dec 24)
- [x] Old v3 modules removed from `core/`; uncommitted edits to them are kept in `context/old_rules_v3_edits.patch`
- [ ] The user to review content invented where the rulebook names something without details (`data/v4/world.json`)

### Gameplay features
- [ ] Unique nation mechanics, four first and then the other 14
- [ ] National unit abilities, which are only text today
- [ ] Nation starting kits from the world bible
- [ ] 4th-Energy roads for each nation's own estate
- [ ] One shared offer/accept/refuse system for loans, ship sales and contracts

### Fleshing out mechanics
- [ ] Make road destruction actually happen
- [ ] Replace approximated nation perks and cloned special units with real ones
- [ ] Settle which nation designs are current, and add Delavresse and Vask to the rulebook

### Balance
- [x] First playtest: 24 computer games and one with four typed players, logged; first price changes (Dec 26, [playtest_2026_12_26.md](playtest_2026_12_26.md))
- [x] Land without types, Expand by whole territories, homesteaders, Develop as a commitment, action cards, the Exchange and city-states, in rules, screens and computers (Dec 26; v4_build.md section 16). A guaranteed region card was rejected
- [x] 48 computer games on the new rules; land output, Prosperity, Realm and homesteaders lowered after the first 24
- [ ] A use for piled-up goods that costs no Energy (computers end with about 100 Materiel). Parked Dec 26: tune resource costs, or add dearer late-game things to spend goods on
- [ ] A reason for war between neighbours (the rulebook's north star; 9 battles between nations in 24 games)
- [ ] Computers build Forts and use Dossier, Smuggled Cargo, Company Charter and Charity
- [x] Race target: 18, from rulebook v4 (Dec 24)
- [ ] Rein in trade
- [ ] Check war strength by player count, and weak Build and Explore plans (these figures predate v4)
- [ ] Set targets first, such as game length in rounds and win rate by plan and nation
- [ ] Check how the sparser road network changes army movement
- [ ] Tune mini-hex resources (`godot/core/hex_resources.gd`): single-resource regions, enhancement boost and cost
- [x] Test the fix for all-human games not dealing cards (`godot/ui/app.gd` `run_cpus()`): start a hot-seat game with no CPUs

### CPU development
Design: [cpu_design.md](cpu_design.md). Feature gaps: [implementation_audit.md](implementation_audit.md).

- [ ] Raise national units
- [ ] Watch computers make war, claim, deal and sue for peace in full games (built Dec 25, checked on hand-made positions)
- [ ] Play each new nation mechanic, built alongside the mechanic itself
- [ ] Make difficulty levels meaningfully different

### Technical
- [ ] Finish the 4.8 upgrade
- [ ] Grow the tests; there's one 120-line test file
- [ ] Split the largest files (`rules.gd`, `game.gd`)

### UI
- [ ] A list of pain points from playing, which should drive this
- [ ] Less text, more icons: the user to approve the list in [icon_audit.md](icon_audit.md), then the art ([prompts](../art_prompts/README.md), first pictures reviewed in [REVIEW.md](../art_prompts/REVIEW.md)), then the screens one by one
- [ ] Redraw a drained marsh's ground and height without rebuilding the map
- [x] Tooltips that come at once and explain every icon, and why an action is unavailable (`ui/tips.gd`, `data/v4/icon_tips.json`, Dec 25)
- [x] Region panel with true territory shapes; choices as picture boxes with a confirm button; fuel shortage on a map; Estates, Goods, Wonders, Score, Log with icons (Dec 25)
- [x] Side panel without scrolling, build popup on an empty slot, army tabs, territories named region + type; Works gauge; tip over a territory; keyword boxes beside cards; new card look; End turn (Dec 25)
- [x] Map look J, "colour where people rule": ruled land painted in full colour, the rest left as a pen drawing, on tiers like stacked paper with a pen line and light shade (picked and built Dec 26)
- [x] Nations as a web of relations with reputation rings; deal sheet with two trays; a named diplomat who reports (Dec 25)
- [x] Morale flags, titles, Claims, supply and the price of starting a war on the screens (Dec 25)
- [ ] Art for envoys, titles and morale (prompts 61 and 64 of set 2); card pictures wait until the card list settles
- [x] Card texts rewritten, with icons in place of the words for goods (`ui/icon_text.gd`, Dec 25)
- [x] Loading screen, with the match and the map made on another thread; hex grid drawn as floating tiles; layer of goods over the map (Dec 25)
- [ ] Art set 2: card frames, units, military buildings, land icons, nation estates and the panel frame are in (Dec 26); relics, morale and title medals, envoys, loading screen and card back still to make (`context/art_prompts/set2/`)
- [x] Armies look like one body: massed men with one outline round them, counters as a setting (Dec 25)
- [x] Named generals, renameable; new units may join an army in the region (Dec 25)
- [x] Every territory has at least 2 small hexes on the map; before, up to 78 of 488 had none (`MiniHex._grow_fragments`, Dec 25)
- [x] A playback of each round on the map: marches, sailing, battles, retreats (`map3d/round_play.gd`, Dec 24)
- [x] Unit, army and fleet cards with icons, bars and trait labels (`ui/unit_card.gd`, Dec 24)
- [ ] Map legibility, then onboarding or a tutorial

Full findings, style guide, icons and art assets still to make: [ui_review.md](ui_review.md).

- [x] Draw distinct menu icons (several still reuse resource icons) (Dec 23)
- [x] Redraw card faces and resource bar plaque in the new white-and-ink style (Dec 23)
- [x] Rebuild Nations, Estates and Goods as compact rows (Dec 23)
- [x] Results screen, setup and main menu layout, restyle the simulation lab (Dec 23)
- [ ] Decide on the smooth-elevation prototype; if kept, move elevation into the rules
- [x] Field-manual ornament drawn in code, and the card is carried by the pointer when dragged (Dec 23)
- [ ] Ornament that needs supplied art (sheets A-C in [ui_review.md](ui_review.md)): engraved frame corners and edges, the draped centre column, crest wreaths with crown and drapery
- [ ] Painted vignettes for title, results and empty states (sheet E)
- [ ] Card frames, icon sheet and paper grain as art, if the drawn ones are not enough (sheets F-H)
- [ ] Alpha re-exports for wonders, landmarks, lands, alchemist and partisan (sheet I); the automatic cut damages them
- [x] Ink-and-watercolour map with flowing terrain, region borders, rivers, roads and sketched-paper fog (`map3d/ink/`, Dec 23)
- [x] Card hand along the bottom edge, pile grids, energy seal, pen-nib cursors, region titles from `data/region_names.json` (Dec 23)
- [x] One ink look (pen): even border lines, strokes that follow the slope, grey rock and snow caps, cliffs and beaches, green/autumn/blossom trees, smooth roads (Dec 23)
- [x] Every outline the same width at any zoom (`OUTLINE` in `ink_wash.gdshaderinc`); inked crests and gullies on mountains (`FlowTerrain.draw_ridges`); a tall palace for capitals (Dec 23)
- [x] A wide army stands on one joined, outlined base under one banner (since replaced by one outline round the men, `pieces/army_mass.gd`); important buildings stand on outlined plots (`Structures.PLOTS`, Dec 24)
- [ ] Ink map follow-ups: fleets, jungle and city ground, fog edge on steep ground
- [ ] Relayout the game screen when the window changes shape

### Animations
- [x] Cards on springs: pick up, swing, reorder, draw, play, discard, reshuffle (`ui/fm_hand.gd`, Dec 24)
- [x] Buttons, popups, side panel, counters and the wax seal answer (`ui/feel.gd`, Dec 24)
- [ ] Tune the feel after the user has tried it (`_step`, `_swing` in `ui/fm_hand.gd`)
- [x] Armies march hex by hex: range, best route on hover, click to plot, click again to go, move bar (`Terrain.march*`, Dec 23)
- [x] Marches reach only as far as this round's move points; no routes over several rounds (Dec 23)
- [x] March planning marks the small hexes on the ground, cut as the land is (`Map3D._mark`, `flow.mark`, Dec 26; floating tiles before)
- [x] Wide armies: up to 5 chosen, joined hexes, one a unit; thin armies fight at -1; covers block enemies and trade (`a["cover"]`, `MiniHex.footprint`, Dec 23)
- [x] Armies and fleets lift the fog as they move, also on the way (`MiniHex.scout`, `Map3D._lift_fog`, Dec 23)
- [x] Menus open as popups in the middle of the screen; Units menu with a card for each army (Dec 23)
- [ ] General portraits: `art/fm/generals/<type>.png` replaces the drawn placeholder (`ui/general_portrait.gd`)
- [x] Fleets are ships that sail between anchorages in open water (`Map3D._sea_spot`, `_course`, Dec 24)
- [x] Planned marches and sailings are drawn as arrows (`Map3D.show_orders`, Dec 24)
- [x] Trade routes with their merchant, occupied land hatched, Restless land flagged (`Map3D._draw_signs`, Dec 24)
- [x] Zoomed out, the map becomes a political plan with crests, names and flags (`map3d/plan_marks.gd`), and a button or V looks straight down (`Map3D.set_bird`, Dec 25)
- [x] Choosing where to build (or settle, cede) floats tiles over every territory on offer, with a heavy ring where the building would stand (`Map3D.show_sites`, `Game.pick_place`, Dec 25)
- [x] New top of the screen: score plate, nation plate (opens the Log), estates strip with speech notes (`ui/estates_bar.gd`), goods and four menus at the right (Dec 25)
- [ ] Write the estates' own lines in `data/v4/estate_lines.json` once the estates are final (all slots empty; neutral lines show meanwhile)
- [ ] Battles: figures that attack and fall (now a ring, the winner's name, and the retreat)
- [ ] Map: construction appearing, territory changing owner, roads and rail being laid

### Sound and music
- [ ] Music: a theme, a peacetime loop, a war loop
- [x] Placeholder sounds for the interface, events and map, with a theme and room tone (`tools/make_sounds.py`, `ui/sfx.gd`, `audio/`, Dec 24)
- [ ] The user to listen, then replace the placeholders

### Art
- [ ] Real card paintings
- [ ] Crests and leaders for Delavresse and Vask
- [x] 3D models: 24 kinds of land unit, 11 of ship, 30 developments, territory types, 10 wonders found and restored (`map3d/pieces`, `map3d/structures`, Dec 24)
- [ ] Model follow-ups: square sails and thin masts go black edge-on, banner pole through machines, Horror reads as a spider, pieces standing on roads, level ground under buildings added mid-game, pirate haven has no state field
- [ ] A consistent icon set

### Multiplayer
- [x] The host runs the game, with lobby, seals, timers and reconnecting on screen: stages 1-3 of [multiplayer.md](multiplayer.md) (Dec 24)
- [ ] Play a round between two real computers
- [ ] Steam connections (stage 4): needs the Steamworks app id

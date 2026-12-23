# Twilight of the Old World (Godot)

**Development is Godot-only from Dec 19, 2026.** `data/content.json` is the source of truth for all content and
rules values: edit it directly. The old Python simulator is frozen in `../archive/`.

Godot 4.6, GDScript. The rules core runs with or without a screen.

## Run
- Play (seat 0 is you, the rest are CPU): open the folder in Godot 4.6 and press Play, or
  `godot --path . -- seats=6 seed=6000`
- Headless batch: `godot --headless --path . -s res://tools/batch.gd -- 6 6000 50`
- Tests: `godot --headless --path . -s res://tests/test_core.gd`
- Screenshot after N CPU rounds: `godot --path . -- seats=6 seed=6001 autoplay=7 screenshot=/tmp/shot.png`
- Balance runs: `godot --headless --path . -s res://tools/batch.gd -- <seats> <seed> <games> [normal|hard] [legacy|x] ['rules json']`
  (set `STATS_DUMP=/tmp/s.json` to write every stat per game); VP sources by plan: `tools/vp_sources.gd`

## How to play the slice
Click a card in your hand, then a mode: Order (+Industry; builds tiers at that region at end of turn),
Sell (Gold), Expand… / Set sail… (then click a highlighted region), Ministry (+2 Gold, +1 Industry). End turn.

## Layout
- `core/` rules: `GameState` (data), `Rules` (setup, plays, ledger, growth, overseas, scoring), `Match` (turn order)
- `ai/cpu.gd` utility-scoring CPU (port of v8/bots.py, slice)
- `ui/` map (hex, drawn in code) and HUD
- `data/` content (`content.json`, hand-edited) and worlds

## In this slice
Setup, decks, draw 5 / 3 Energy (4th from round 12), Order / Sell / Expand / Set Sail, end-of-turn development,
ledger (income, population Grain, warehousing), organic growth, voyages, overseas links and upkeep, contact
tracking, Dominion and Development scoring, deterministic seeds.

Not yet ported: armies and battles, navy and pirates, market, enhancements, estates, magic, intrigue,
diplomacy and war, awards. See the implementation plan doc for the milestone order.

## Rules v2 (in progress)
All-CPU games now use simultaneous turns (plan on a snapshot, resolve by step). See docs/SIMULTANEOUS.md. Map style 7 = field manual; `Map3D.minihex` (or MAP_HEX=0.19 in sim_cli renders) draws territories as clumps of small hexes.

# Holistic mechanics pass — shared brief for the design team

## The game
"Twilight of the Old World": multiplayer strategy / roguelike deckbuilder / civ game. Free-for-all, 4–8 seats,
~2 hours, 18 rounds. Late-1800s fictional pastiche (invented nations loosely inspired by real ones) with a
technoarcane toy box (brass, glass, a thin "Veil" between worlds, magic circles). Each turn a nation draws a hand
(region cards for land it owns, action cards, signature cards, issue cards), spends Energy (3, a 4th later) to
play them, armies and fleets act on a territory map with terrain, and an end-of-round phase runs the goods
ledger, growth, markets, war, scoring tracks. Each nation has a public plan (build / explore / trade / war,
plus some "subvert" spy players). VP comes from many tracks; most points are awarded at the end.

Development is now **Godot-only**. The code is the source of truth:
- `/home/claude/kleinstaaten/godot/core/*.gd` — rules (rules.gd = setup, plays, growth, scoring; economy.gd;
  military.gd; battle.gd; society.gd = estates, petitions, issues, war measures, city-states; magic.gd;
  intrigue.gd = spies; territories.gd; terrain.gd)
- `/home/claude/kleinstaaten/godot/ai/cpu.gd` (utility CPU), `ai/brain.gd` (personality layer)
- `/home/claude/kleinstaaten/godot/data/content.json` — every table: UNITS, UNIT_DEFS, NATIONS, NATION_UNITS,
  CARDS, SIGNATURE, ENH (enhancements), AWARDS, ISSUES, CIRCLES, WONDERS, LANDMARKS, WAR_MEASURES, POLICIES,
  ESTATE_*, SHIPS, RULES (all tuning values) …
- `/home/claude/kleinstaaten/design/holistic/design_doc_v08_to_v10.txt` — design doc for supply, navy, growth,
  land tracks, contact, territories, terrain (older systems are only in code)
- Stats per game, 4 seats: `stats_python_4seat.json` (reference simulator, 120 games, cleaner) and
  `stats_godot_4seat.json` (120 games). Key: play_* = card plays by mode, vp_* = VP by source (whole table,
  sum ≈ 111 per game across 4 nations), rite_*, covert_*, enc_*, issue_*, wm_*, cs_*, …

Do not run the game or long simulations; read code, content and stats. Python is installed if you want to
crunch the JSON.

## What the user asked for
A holistic pass on ALL mechanics at once (piecemeal changes cause seesaw rebalancing). Every mechanic should be:
1. **Interesting** — a real decision with trade-offs, not an autopilot default.
2. **Meaningful and impactful** — it moves the game; it can win or lose games.
3. **Comprehensible** — a new player can explain it in two sentences; no hidden formula soup.
4. **A real decision space** — several viable ways to engage, state-dependent, not one dominant use.
5. **Offsettable** — a nation that does NOT pursue it can compensate elsewhere or defend against it (how much
   can vary by mechanic: some are core and touch everyone, some are optional side-paths).
6. **Integrated** — it hooks into the core loop (cards / Energy, the goods ledger, the map, the VP race), not a
   parallel minigame.
Also: rebalance national asymmetry and powers; redo the core military units as a generic roster (any nation, in
the abstract) where every unit fills a real niche at different scales or situations.

## Diagnosis so far (from stats)
- Petitions ≈ 27% of all VP and Awards ≈ 20%, almost identical across plans — a flat bonus, not plan identity.
- Tiny tracks: City-state quests 0.2 VP/game, Relics, Intelligence, Landmarks, Capstones each < 1.6; only the
  Merchants capstone is ever reached.
- Battles: attackers win 97% (CPU attacks only at ≥1.5× strength, defender has no decisions).
- Region cards: "produce your signature good" is the default play (~34/game) vs muster from region 3/game.
- War measures: War Bonds is half of all picks. Covert: "steal" is almost the only action.
- Expeditions: pay 4 Gold → random encounter. Peace: formula, no terms.
- Market/storage: ~400 goods spoil per game; exports automatic — no tension.
- Loyalty/lean: 12 strain events, 0.03 defections. Veil: turbulence 72/game, 0.7 breaches.
- City-states: annexed 0.7, quests 0.2, mercs 0.2. Navy: mostly vs pirates.
- Magic: ~19 circles in the world, ~3 ever allied; rites (22/game) are mostly economy substitutes.
- Estates: 31 card offers/game, tiers rarely change play.
- War plan wins 1.2–1.5× its fair share; explore and build ~0.75×. Only war may attack neutral kingdoms early.
- Terrain: 56% of battles in open ground.

## Output (write ONE markdown file at the path your task names)
Sections:
1. **Current state** — how your mechanics work now (brief, cite file/function), what the stats say.
2. **Problems** — scored against the six criteria above.
3. **Proposal** — the redesigned mechanics, concrete enough to implement: rules, numbers to start from, card /
   table changes, CPU implications. Prefer fewer, deeper mechanics; cut or merge vestigial ones.
4. **Interfaces** — exactly what your proposal needs from / gives to other domains (economy, military, growth/map,
   scoring/society, arcane/intrigue, nations). Flag anything that touches VP totals.
5. **Offsets** — for each mechanic, how a non-pursuer competes or defends.
6. **Risks and open questions.**
Keep it under ~2,500 words. Be opinionated; mark confidence.

# Project context

This file is the hand-over for anyone (person or AI assistant) picking up *Twilight of the Old World*. It
records what the game is, the decisions taken so far and why, how the code is laid out, and what is left.

## The game in one paragraph

A free-for-all strategy game for 4 to 8 players, about two hours. Each player leads a nation through the end
of an age: a roguelike deckbuilder (your hand is your land and your court) crossed with a civ game (territory,
armies, trade, diplomacy). Rounds are simultaneous: everyone plans in secret, then the round resolves in fixed
steps. The first nation to a points target triggers a short countdown; most points then wins.

## The setting

- The Sorcerous Empire of Aio collapsed long ago. The "old kingdoms" are its declining successor states.
- Magic is finite and fading. Every rite spends a shared Veil Reserve that never comes back. Most nations are
  industrial and mundane; some ration magic, several refuse it. None is a full magic kingdom.
- The world is in a harsh transition from the old world of magic and Veil-creatures to a new world of steel,
  rail and mathematics.
- The source for lore is `world_bible_expanded.pdf` (18 nations, pages 5 to 77). Its second half (pages 78
  to 139, the player appendix) is inspiration for units and mechanics, not a source of truth.

## Decisions log (in order)

Design direction and rules, as decided by the designer:

1. **No reaction cards and no timing mechanics.** Turns are simultaneous.
2. **War is instant** (no declaration delay). Declaring is either announcing it or marching into a nation's land.
3. **Land changes hands only by peace deal**, apart from conquest of a capital's last region.
4. **Spy contests are fixed but hidden**: the values are known only to their owner.
5. **The 4th Energy** comes only through development, via estate roads (one per estate).
6. **No leader brake.**
7. **Army size is public, composition is hidden.** A spy action reveals stats and units.
8. **Commerce is counted live, blockades are never banned.** Coastal guns (Coastal Battery, an immobile unit)
   and a fleet-sabotage spy action fight blockades.
9. **Up to 8 players, hot-seat or online**, with Timed or Ready round modes; when everyone else is ready the
   last player gets a clock.
10. **Map: mini-hexes.** Territories are clumps of small hexes and regions are clumps of territories. Only
    territory and region outlines are drawn. Lakes are their own hexes.
11. **v3 rules:** territory types with more variety, storage expandable in several ways, 5 estates per nation,
    one deck of land and court cards (court cards are spent), stochastic expansion (3 to 7 hexes), fog of war,
    great powers and NPC kingdoms merged into "old kingdoms", alliance lock (no war on a defensive ally),
    end-of-round 3-card draft (skip for gold, or pay to skip with a big deck), unit move stats in mini-hexes,
    formations, contests show odds then roll, merged actions (work+harvest, settle+voyage), intrigue cards that
    cost spies, organic blockades, in-round peace talks, a Summit triggered by global unrest with 2 random
    measures, race to X points then Y more rounds.
12. **Generals:** every army has one, chosen from three random options, with a specialty.
13. **Nations:** 18 from the world bible. Each player is dealt 3 to choose from (2 at 7 to 8 players).
14. **Units:** a broad common pool; each nation can raise only what fits its lore. National units are about
    half of each nation's roster, land and sea.
15. **Unique mechanics:** each nation gets one gameplay axis of its own. Proposed in
    `docs/unique_nation_mechanics_proposal.md`; not built yet.
16. **Roads come with world generation.** Rails are built in play. Roads can be built, and fighting destroys
    them mini-hex by mini-hex.
17. **Terrain:** each territory has one height, neighbours differ by at most one step, and the renderer blends
    heights visually into ranges and valleys.
18. **Look:** the field-manual watercolour style of `reference/` (resource bar with emblems, framed card faces,
    army panel). Full-screen 3D map with everything floating above it; the hand fans in an arc.
19. **Miniatures as 2D cut-outs on the map were rejected.** Units will probably need 3D models (not started).

## Code layout (`godot/`)

| Path | Role |
| --- | --- |
| `data/content.json` | All content and rule values. Nations and units are generated into it by `tools/build_nations.py`. |
| `core/game_state.gd`, `player_state.gd` | The data. |
| `core/rules.gd` | Setup, plays, orders, round resolution, scoring, Summit, draft, nation hooks. |
| `core/match.gd` | Round flow: simultaneous planning on snapshots, human plans, round modes, the nation deal. |
| `core/military.gd`, `battle.gd` | Armies, fleets, battles, odds, wars, peace talks. |
| `core/society3.gd` | v3 society: Support, petitions, Ministers, 4th-Energy roads, Bazaar, alliances, disputes, double time, footprints. |
| `core/terrain.gd` | Terrain, territory types, movement, roads and rails. |
| `core/economy.gd`, `society.gd`, `magic.gd`, `intrigue.gd`, `territories.gd` | The other systems. |
| `core/snapshot.gd` | Clones state for CPU planning. Add new state fields to its prop lists. |
| `ai/cpu.gd`, `ai/brain.gd` | CPU players. |
| `map3d/` | The 3D map: organic map, mini-hex layer (`minihex.gd`), terrain shader (style 7 = field manual), fog, roads. |
| `ui/fm.gd`, `fm_card.gd`, `fm_hand.gd` | The field-manual UI kit: theme, frames, card faces, the fanned hand. |
| `ui/game.gd` | The game screen. `ui/choose.gd` is the nation-choosing screen. |
| `ui/art_map.gd` | Which placeholder painting goes where. |
| `ui/fm/` | Generated UI art (by `tools/gen_fm_ui.py`) and the IM Fell English fonts (OFL). |
| `art/fm/` | Placeholder paintings cut from the reference sheets by `tools/slice_art.py`. |
| `tests/test_core.gd` | Core tests. |

Rule flags in `Rules.q` (all default on): `minihex_rules`, `v3_actions`, `court_spent`, `draft`, `v3_world`,
`race`, `veil_reserve`, `v3_peace`, `v3_voyages`, `v3_war`, `cpu_fog`, `simultaneous`, `v3_society`.

## Tools

Run from `godot/`:

```sh
godot --headless --path . --editor --quit                          # register classes after adding files
godot --headless --path . -s res://tests/test_core.gd              # tests
STATS_DUMP=/tmp/s.json godot --headless --path . -s res://tools/batch.gd -- 6 9600 10 normal x '{}'
godot --headless --path . -s res://tools/hs_test.gd                # a 2-human hot-seat game
python3 tools/build_nations.py                                     # rebuild nations and units in content.json
python3 tools/gen_fm_ui.py                                         # regenerate the UI art in ui/fm
python3 tools/slice_art.py <folder of sheets>                      # cut placeholder art sheets into art/fm
```

Screenshots need a display (on Linux, `xvfb-run -a -s "-screen 0 1920x1080x24"` in front):

```sh
SHOT_OUT=/tmp/ui.png SHOT_ROUNDS=9 godot --path . --rendering-driver opengl3 --resolution 1600x900 res://tools/ui_shot.tscn
SCENE=res://ui/choose.tscn SHOT_OUT=/tmp/c.png godot --path . --rendering-driver opengl3 --resolution 1600x900 res://tools/shot_scene.tscn
```

`ui_shot` also takes `SHOT_TAB`, `SHOT_DRAFT`, `SHOT_SUMMIT`, `SHOT_HOTSEAT`, `SHOT_HOVER`, `SHOT_NOFOG`,
`SHOT_ZOOM` and `SHOT_MOUNT`.

## Status and next steps (Dec 22, 2026)

Done: everything in the decisions log except items 15 and 19, plus a field-manual UI with placeholder art.

Next:
- Agree and build the unique nation mechanics (the proposal suggests Aurebor, Qolla, Amoridad and Kahedriya first).
- National unit abilities (they are text only today), nation starting kits from the bible.
- A balance pass. Known issues: nobody reaches the race target (mean final score about 29); alliances never
  form (relations rarely reach 7); border disputes and road destruction almost never happen; trade
  over-performs; CPUs rarely raise national units.
- Real card paintings, crests and leaders for Delavresse and Vask, and 3D unit models.
- Online simultaneous planning (hot-seat works; online peers still plan one after another).

## Where the docs live

The `docs/` folder holds markdown exports. The live, editable versions are Claude Docs:
- Rulebook v4 (current design; implemented, see `docs/v4_build.md`): https://claude.ai/artifact/AUzretbdrKYJer9Basfgbt
- Rules review synthesis: https://claude.ai/artifact/FEAV8sY5W4xEv25qaTErci
- Rulebook v3: https://claude.ai/artifact/To27BEq5WGEtCsR7MfrtDW
- Rulebook v2: https://claude.ai/artifact/1FGd4ZTNwHqDPjuxuXpb5N
- Holistic redesign v2.0: https://claude.ai/artifact/V9kKjVXss7fFTP73kbcxVR
- Unique nation mechanics proposal: https://claude.ai/artifact/7naWfhJsgtyWhF6MxkHUAr

`godot/docs/V3_STATUS.md` has the detailed list of what is in and what is not.

## Rulebook v4 decisions (Dec 23, 2026)

- Direction A, "the deck is the state", plus wonders as contested map points. Model: Twilight Imperium (simple mechanics, emergent clash).
- No leader brake. The fading Veil is setting and a resource, never a game end. Target length 2 hours. The bible is canon.
- Estates are favour tracks (0–5) that work as mini tech trees: objectives, 1-of-3 branching rewards (resources, cards, card enhancements, deck thinning, points, 4th Energy); offences lower favour, and at 0 add Grievance Issues.
- Issues carry a penalty and a resolve cost. Trade routes are consensual treaties (a card in both decks); the Bazaar needs no consent.
- Army frontage: paint 1–5 contiguous mini-hexes (at least 1 unit each) within one round's move; simultaneous stepwise movement; columns on roads, 2-wide blocks off road, deploy on the last step; engaged-only combat, flanks, envelopment, breakthrough.
- Live scoring; provisional targets 20 (4–5 players) / 18 (6–8), 2-round countdown, backstop round 14.
- The code implements v4, population rules included (Dec 24); `docs/implementation_audit.md` lists what is thin.
- Dec 24 update: territory output is passive (paid at Upkeep, shown in a Total War-style ledger). Region card actions are Levy (collect base output again), Muster, Expand, Develop. Tiers and Taxes removed. Developments: buildings on territories, picked from a standing offer of 3 on the card (1 anchor + 2 drawn, ~70/25/5 rarity), rising cost, 1 slot per territory + a charter slot for the whole region, Yields vs Riders, captured with the land, razed only by occupiers. Engineers' Survey card; a Market can appear as a Dispatch option (buy cards, removal, upgrades, Gold-paid developments, mercenaries); the Bazaar and storage limits are cut (goods move only through deals, treaties and spending). The draft is now the Dispatch: event-flavoured card picks, the only pick between rounds. Card improvements are "upgrades"; buildings are "developments".
- Dec 24 (later): Summit and Global Unrest cut. Diplomacy rebuilt: offers answered and binding within Plan (escrow for multi-round payments), Surety bonds, treaties public or secret, cession only of occupied land with 2+ battles, forced annexation at war score 6, Honours once per game per granter, Renown starts 3 and scores at end (6+: 1, 9+: 2), Pariah at 2 or less, Broken Seal Issue. Intrigue: Spymaster starting card, visible odds, Watch/Sweep counterplay, Dossier/Steal/Sabotage/Incite. Trade routes: Caravan/Merchantman cost, first trip then standing route for 8 rounds, income from destination wealth, journey time from distance, auto-reroute 2 hexes clear of foreign armies (pays nothing that Upkeep), transit fee, Embargo law. Estates: favour 0-5 starting 2, public likes/hates that conflict, objectives, neglect check every 3 rounds; 0-1 add Grievance Issues and penalties, 4-5 better rewards and a patronage power; rewards rarely points (own estate's capstone only). Unrest Issue renamed Disorder.
- Dec 24 (population): per-territory people, never spent. First 2 per territory eat free, then 1 Grain per 4; growth +1 per territory with room when there is spare Grain (reads, doesn't spend); room by type (Wilds 2, land 4, towns 6, Capital 10); hunger costs up to 2 people and a Disorder Issue (Famine Issue cut). Labour = 1 Works per 3 people + printed Works, set at Plan, unused lost; projects (goods up front, Works over rounds, max 2 open, spare labour flows in automatically). Manpower: muster cap 2 + 1 per 3 people (mercenaries exempt). Garrison 1 Militia per 3 people. Battles cost no people; siege rounds cost 1, burning the land 2. City = 8 people (kept until below 6): 2nd slot, +1 Walls, 1 point, needs 1 Luxuries/Upkeep; City build cut. Fuel is a stored good: Forests 1 Materiel + 1 Fuel, Mines ore or coal, Capital 1 Fuel; burned at Upkeep per 2 rail, steam unit, industrial development. Route income 1 Gold + 1 per 3 people at destination, max 4. Migration only via Dispatch cards.
- Dec 24 (population rework): territory people vs capacity (base by type + each development's printed housing/jobs). Nation-wide Grain pool: 1 Grain per 4 people; spare Grain brings 1 person per 2 spare (max 1 per 3 territories/round), placed by weighted random (gap, road/rail, fresh developments; one priority region doubles weight); shortage shrinks people until demand meets supply (same rate cap) plus a Disorder Issue. People = effectiveness: Yield developments scale with people/capacity; base output and Riders don't. Muster raises up to 1 unit per 3 people in the region, each unit still paid in full. Base Works per territory (land 1, towns 2, Capital 3) + developments = labour. No formal Cities (visual density only); scoring Prosperity 1 per 10 people; slots per territory land 1, towns 2, Capital 3.
- Dec 24: effectiveness is now staffing — people fill base capacity first, then developments in build order (each has its own housing; full/half/none); building never lowers output; each new development brings 1 person if Grain allows; losses hit newest first.
- Dec 24: applied panel v2 fixes — Capital +1 Grain; people eat first at 1 per 5, then armies; spare = this round's surplus; growth 1 per spare Grain (cap 1 per 3 territories); priority region gets first arrival; shortage in reverse settling order, Disorder only on 2nd round; unfed armies lose morale -1/-2/-3 (each point -1 edge), desert at 0; base Works only towns/Capital +1; no siege store (besieged surplus lost, all costs local, no Disorder); burn the land as own action; occupied people inert; Muster min 1, ships count; new land starts 1 person; Prosperity 1 per 8. Rising Develop cost kept for testing; drift rejected.
- Dec 25: Energy kept (name unchanged) as a variable budget: 3/round (+1 estate reward from favour 3, round 4+), costs 0-3, Levy/Muster 1, Develop/Expand 2, Restless +1, treaty cards 0, some cards offer 'X Energy or fewer Energy + goods', a few cards grant Energy at a price, no default carry-over (only via card effects like Standing Orders), nothing grants Energy per territory, draw capped at 8. Goods-costed-cards refactor rejected unanimously by the panel.
- Dec 25: rulebook adds 'Bending Energy and draw' (Slay the Spire patterns: bursts with a price, delayed, storing, refund, X-cost, cycling, discard triggers, dead-card Issues, shared; trade-off relics; limits: Energy cards spent, max 6 Energy/round, 0-cost never draws, draw cap 8, one Energy relic per nation).

## Dec 25: diplomacy rewritten (open war, reputation, simple deals)
After five panels (woven, Terms, fresh, Envoys, open war), the designer chose:
- No declaration of war. A pair becomes Hostile at the first hostile act and stops after End War or 3 quiet rounds.
- The costs of war are organic: +1 edge on home ground, supply cost growing with distance (held land counts as home), and sight of armies near your border.
- War score is weighted (occupation by people, armies on soil, battle losses, might, morale) and is spent on Claims (3/5/8) and peace terms.
- Deals: X for Y, answered yes or no, live in Plan, 2 terms a side, neighbours only. Demands are allowed ("give me X or war"). Estate and region reactions are visible to yourself only. A named diplomat presents everything.
- Treaties (Non-aggression, Open Border) sit on the relations row. Breaking one: −3 reputation, a Grievance and +3 war score to the victim.
- A cause softens the morale and reputation cost of a hostile act. It comes from a Grievance, a low-reputation target, Propaganda or a border dispute.
- Reputation is one bar (0–10, start 5) with titles that have small effects. High scores points; low brings real costs, so deals only work when backed by force.
- Region morale (0–4) multiplies output and sits beside army morale.
- Cut: offer screen, treaty cards, Surety, Pariah, Spymaster and agents, Watch and Sweep, forced annexation, Renown.
- Open: reputation and title point tiers, war score weights, and scaling the points target to around 100.

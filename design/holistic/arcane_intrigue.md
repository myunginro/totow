# Arcane & Intrigue — holistic proposal

Author: arcane/intrigue designer. Scope: circles, mages, rites, the Veil, the Fey Court, arcane enhancements, landmarks, relics, delving, expeditions and encounters, spies and covert actions.

---

## 1. Current state (code + stats)

**Circles** (`magic.gd: init_circles`). Each non-GP region has an 18% chance of a circle (33% for 5 "mystic" types), so about 19 per game. Only `seats/2+1` start revealed. Others are found by develop (1.1/game), enhance (0.8), search (0.6–0.8) or delve (0.15), so **only about 6.5 of 19 circles are ever revealed and 3.3 are allied**. `court()` pays a one-shot demand and gives +1 favour. At 2 favour the circle is allied forever, or until conquest resets it.

**Mages and rites.** `start_turn` refills mages each turn to the sum of allied circle sizes plus hedge wizards. `rite()` spends 2 mages. **Court and rite are free commands (`commands.gd` "court"/"rite"), outside Energy and the hand.** The CPU's `magic_turn` (cpu.gd ~1030) spends every pair of mages each turn if the value is above 0.5. That is autopilot. 21 rites, about 22 casts per game, mostly economy substitutes: glamour 3.3, labour 2.9, smuggle 2.3, harvest 2.2, mindtake 2.1, cure 1.9, assassinate 1.75. War rites are near zero (ballistics 0.03, blast 0.19, storm 0.19).

**Veil.** `magic_use` adds turbulence and rolls an incident. `veil_round` decays it ×0.8, and a world breach needs turb > 30. About 4 turbulence per round gives an **equilibrium near 20, below the breach line**. Results: incidents 3.3/game (a region is restless for one round), breaches 0.75 (0.63 of them self-inflicted mishaps), warded 0.4. A breach is a retained issue that a 3-unit army absorbs by losing one unit. The Veil is invisible and harmless, so nobody manages it.

**Arcane enhancements** spend a mage, or do nothing (`enh_no_mage` 1.1/game). Battle Wizards/Onmyoji spend mages to muster.

**Landmarks.** 5 fixed sites, 1.6–2.0 VP/game. The Door opens 0.5×/game. Delving (1.8/game) is a 35% relic / 20% Pentagramaticon / 30% Hex lottery.

**Expeditions** (`society.gd: expedition`) cost 4 Gold and give a pure lottery. **21% of outcomes are an unwanted Fey Debt.** About 10/game. Relics give 1.2 VP/game from a `relic_vp` 1–2 roll.

**Intrigue** (`intrigue.gd`). Covert is a region-card mode with three context-built options. Slot 1 is self-help (purge/seek/counterintel). Slot 2 is incite on the best adjacent rival region. Slot 3 is dossier/sabotage when at war, otherwise **steal from the top-VP rival**. The CPU values steal at `2.0 + 2.5 if spies ≥ 3` (cpu.gd `covert_value`). Result: steal 4.7–5.3 of 5.2–5.6 covert plays per game, incite 0.3–0.5. Resolution is d6+2/spy against d6+defence+2. Python bands: 69% success/great, **discovered 1%**, so there is no real risk. Defence is passive (`spy_defence = spies/2 + security`). Intelligence VP is 1 per 2 "coups", 1.3 VP/game. `subvert_share = 0.0`, so **the subvert plan never appears in the stats.**

## 2. Problems (scored against the six criteria)

| Mechanic | Interesting | Impactful | Comprehensible | Decision space | Offsettable | Integrated |
|---|---|---|---|---|---|---|
| Circle discovery | ✗ lottery | ✗ 1/3 found | ✓ | ✗ | n/a | ✗ ignores map |
| Courting | ✗ one-shot tax | low | ✓ | some (demand types) | ✓ | ✗ free action |
| Rites | ✗ autopilot | low, economy copies | ✗ 21 effects | ✗ always cast | ✓ | ✗ no Energy, no map |
| Veil | ✗ invisible | ✗ 0.1 world breaches | ✗ hidden formula | ✗ | ✗ nothing to defend | ✗ |
| Fey | ✗ random tax | low | ✓ | ✗ | – | ✗ |
| Expeditions | ✗ pay-and-pray | medium | ✓ | ✗ | – | weak (no map target) |
| Landmarks/Relics/Door | flavour only | ✗ <2 VP | ✗ Door rules | ✗ | – | weak |
| Covert | ✗ steal always | low | ✗ 5 bands, hidden defence | ✗ | ✗ defence is passive | weak |

Root causes:
- Magic has no opportunity cost: it is free, refills every turn and is never tied to the hand.
- Magic has no visible risk.
- Discovery and exploration are dice, not targets.
- Spies are a one-shot pool with no persistence, so defenders never act and attackers repeat the cheapest gain.

## 3. Proposal

### 3.1 Circles: a map layer, not a lottery (confidence: high)

- **Rumours.** At setup every circle site shows a **"?" marker in its school colour** (War / Land / Wealth / Mind). Circles become a visible land-grab objective. A circle is revealed when its owner plays that region card in any mode, or when an expedition or survey targets it. Remove random reveal on develop/enhance.
- **15 circles in 4 schools** (cut and merge from 22). Two-sentence rule: *"Each circle has one rite. Its school tells you what it touches."*
  - **War:** Sorcerer's Tower, Runecarvers' Hall, Siege Trigonomancers (merges Trigonomancers and Gunpowder "Wizards"), Necromancers' Crypt.
  - **Land:** Druid Circle, Fey-Touched Grove, Storm-Callers, Shamanic Council (merges Bone-Readers and Birdmen).
  - **Wealth:** Hedge-Wizards, Alchemists' Guild, The Syndicate.
  - **Mind:** Sisterhood of the Veil (absorbs Astrologers), Mind Takers, Assassins' Guild, Clerics' Order, Wizard University (absorbs Liminal Mathematicians; the only "math" circle for the Door).
- Keep circle density at about 18% plus mystic types. Expect about 15 per 4-seat game.
- **Court is a region-card mode (1 Energy + demand)**, not a free command. Allied at 2 favour, maximum 3.
- **Renewal.** Every 4 rounds, on the petition beat, each allied circle restates its demand. If you meet it, favour +1 (max 3). If you refuse, favour −1, and a circle below 2 stops casting.
  - **At favour 3 ("Devoted")** your overchannel (below) adds no Veil strain.
  - Circles become a relationship with upkeep, not a one-off toll.
- **Demands** keep the current DEMAND_TEXT table, grouped by school. War circles ask morale/sacrifice/Steel, Land ask wild-cap/Grain, Wealth ask Gold/Luxuries, Mind ask Hex/Fey Debt/unrest/Renown.
- **Conquest** drops a circle to favour 1, not 0. The conqueror can win it with one court. Circles become a real war prize.
- **Itinerant pact** (confidence: medium). A revealed circle in an **unowned** region adjacent to you can be courted with the envoy mode. While unowned it gives half its users (rounded down). Settling it upgrades the pact.

### 3.2 Mages and rites: costed, school-scoped, with an overchannel gamble (confidence: high)

- Mages still refill each turn to the sum of allied circle sizes (3–4 each). Hedge wizards are found by expedition.
- **Each allied circle puts one Rite card into your deck** (`M:<circle>`, Retain).
  - Playing it costs **1 Energy + 2 mages** and adds **1 strain** at the circle's region (3.3).
  - **Overchannel:** pay +1 mage and +2 strain for the stronger effect.
  - Rites now compete with region cards for Energy, and appear in a hand only once per deck cycle (Retain lets you hold one for the right moment). This kills autopilot.

| Circle | Rite (base) | Overchannel |
|---|---|---|
| Sorcerer's Tower | Battle Magic: one army +1 edge in its next battle this round | +2 edge, and enemy morale −1 before battle |
| Runecarvers | **Ward**: a region gets −3 strain, cannot breach for 2 rounds, +1 defence edge, +2 spy Security | the whole territory |
| Siege Trigonomancers | Sap the Walls: an adjacent enemy Fort/City counts −1 tier this round | the Fort is destroyed if you take the region this round |
| Necromancers | Raise 2 Levy here (no Grain upkeep, disband at round 18) | 3 Levy; the region turns Restless |
| Druid Circle | Bounty: +3 Grain | also **Blight** one adjacent enemy region: it produces nothing next ledger |
| Fey-Touched Grove | Glamour: calm 2 | **Fey Mist**: one adjacent enemy army loses its next move |
| Storm-Callers | Fair Wind: your voyage/fleet +1 speed, +2 export this round | **Tempest**: a sea zone blocks enemy movement and blockade for 1 round |
| Shamanic Council | Far-Sight: reveal every rumour within 2; next expedition draws +1 option | free expedition |
| Hedge-Wizards | Labour: +3 Works | +5 Works |
| Alchemists | Transmute: convert up to 3 goods into another good 1:1 | also +1 Steel |
| Syndicate | Smuggle: +2 export, ignores blockade/pirates this round | also +1 of your most-missing good |
| Sisterhood | Scry: dossier on any one rival (3.6) | dossier on all rivals; see all foreign agents in your realm |
| Mind Takers | Mindtake: place 1 agent in any rival network, no roll | 2 agents |
| Assassins' Guild | unlocks the **Assassinate** covert op (3.6); rite: your next op this round +3 | +5, and it cannot be Exposed |
| Clerics' Order | Exorcise: −4 strain anywhere (anyone's), or remove 1 issue | **close a Rift** (3.3) whose Horror strength is 3 or less |
| Wizard University | Lecture: Prepare +2 | Prepare +2, draw 1 |

The school split puts 4 War, 4 Land and 5 Mind/Veil rites against 3 economy rites. Magic now touches war, land and intrigue.

### 3.3 The Veil: visible, local, manageable (confidence: high on structure, medium on numbers)

Two-sentence rule: *"Magic leaves strain on the region where it is used. A region with too much strain at round end tears open into a Rift that spawns a Horror."*

- **Strain** is a per-region counter, shown on the map. Sources:

  | Source | Strain |
  |---|---|
  | Rite | 1 |
  | Overchannel | +2 |
  | Arcane enhancement played without a mage | 1 |
  | Battle-mage unit fights | 1 |
  | Kaleidoscope | 1 per round |
  | Delve | 2 |
  | Door | 2 |
  | Hostile "Seed the Veil" | 2 |

  **Round end:** every region with strain ≥ **Threshold** tears, then strain decays −1 in every region.
- **The Veil track** is `s.turb`, renamed and kept. It rises by strain added and decays ×0.8. It sets the world state:
  - **Calm** (<15): Threshold 5.
  - **Thin** (15–29): Threshold 4. The **Fey Court** opens (3.4).
  - **Torn** (30+): Threshold 3. Each round the single highest-strain region in the world tears regardless.
- **Pacing.** One rite per round per circle is sustainable. Two rites per round breach in about 4 rounds. Overchanneling every round breaches in 2. **Resting a circle, warding or exorcising is a real decision.**
- **Rift** (replaces the Demonic Breach issue card):
  - The region produces nothing and counts as Unrest.
  - It spawns a **Horror**, a neutral army of strength 3 that grows +1/round to a maximum of 6.
  - Every 2 rounds the Horror attacks the weakest adjacent region, **whoever owns it**. Your magic becomes your neighbours' problem: a diplomatic lever and a reason to watch rivals' strain.
- **Closing a Rift.** Win a battle against the Horror (uses battle.gd, neutral side) or overchannel Exorcise. **Any nation may march into a foreign Rift region without a war declaration.**
  - The closer gets 2 Renown and **1 VP (Arcana track)**.
  - The owner gets the region back. This gives war-plan players a legitimate non-player target and an early fight for everyone.
- **Wards:** the Runecarvers rite, the Ancient Wall landmark, Synod Wardens/"banish" units, and the Clerics' Exorcise rite.

### 3.4 The Fey Court: an optional loan shark (confidence: medium-high)

- Replace random Fey Debt with **Fey Bargains**: 2 face-up offers, refreshed each round, open only while the Veil is Thin or Torn. Fey Grove allies can always see and take them.
- **Taking one costs 1 Energy.** It gives a strong immediate boon plus 1–2 **Fey Debt** cards.
  - Example boons: +1 Energy for 2 turns; a Legend; reveal and +1 favour on a rumour; +6 Gold; a relic; teleport an army one region.
- **Fey Debt card** (dead card, not Retain):
  - When drawn, pay 1 Gold or a region turns Restless.
  - You can clear it by playing it with **1 Energy + 1 Luxuries**.
  - **−1 VP for each Debt still held at game end.**
- **Mirror of the Fey Court** wonder: bargains cost 1 less Debt (minimum 0), and you see 3 offers. Replaces the estate drift.

### 3.5 Exploration: choose a destination, then choose the find (confidence: high)

**Expedition** stays a region-card mode (1 Energy). Pick a *reach*:

| Reach | Cost | Target | Offer | Discovery |
|---|---|---|---|---|
| Survey | 2 Gold | an unowned region or rumour within 2 | reveal its rumour/landmark lead; **Chart** it (its settle cost −1 Works); then pick 1 of 2 Near encounters | +1 |
| Expedition | 4 Gold + 1 Grain | anywhere reachable by land or ship | pick 1 of 3 Far encounters | +2 |
| Delve (Hole holder) | 2 Gold + 2 strain at the Hole | — | pick 1 of 2 Dark encounters | +1 |

- Encounters are face-up choices, like a Slay-the-Spire reward screen. You may always skip and keep the Discovery.
- **Some cards carry a price**, so the pick is a trade-off.
- **Far deck (~14):**
  - Lost Library, Old Map, Folded Hour, Cargo Hold (cards added to your deck)
  - Hedge Wizard (+1 permanent mage)
  - Living Legend
  - Giant for Hire (−2 Gold)
  - Informant (place 1 agent)
  - Hidden Circle (reveal the nearest rumour, +1 favour)
  - Treasure (+3 Gold)
  - Colony Lead (existing `colony_encounter`)
  - Relic (costs 1 Fey Debt *or* 2 strain at capital)
  - Fey Bargain (draws from the Court even when Calm)
  - Beast Lair (gain a Legend but lose a unit)
- **Dark deck (~8):** relics (no price), the Pentagramaticon, Mind Takers rumour, Hex, a Horror waking at the Hole.
- Surveys turn "explore" into a map plan: chart wild land, find circles, then settle. That is the explore plan's missing engine.

### 3.6 Relics: hold for points or spend for power (confidence: high)

- A relic becomes a **Retain card** (`X:<name>`, 8 unique).
  - **Invoke** (0 Energy, exhaust) for a strong effect, *or* keep it for **2 VP at game end** (Arcana track).
  - A held relic takes up a hand slot when drawn, and holding it is a target.
- **Spies can steal relics; capturing a capital seizes one.**
- Examples:

  | Relic | Invoke effect |
  |---|---|
  | Saint's Finger | remove all issues |
  | Iron Crown | +1 Energy and calm 2 |
  | Drowned Bell | close one Rift |
  | Star Chart | free voyage |
  | Black Mirror | dossier on every rival |
  | Pentagramaticon | not exhausted: opens the Door; +1 favour on any court once per round; +1 strain at your capital each round |

### 3.7 Landmarks (confidence: medium)

All landmarks are visible from setup. **1 VP for each landmark held at game end** (Arcana track). Effects:

- **Ancient Wall**: fortress; wards its region (strain never counts); +1 Renown every 3 rounds.
- **Ruins**: unchanged (3 Renown, 1 VP once, claims on neighbours).
- **Kaleidoscope**: each round its holder **chooses** +2 of a good or +1 mage, but it adds 1 strain/round **even if unheld**. An unwatched Kaleidoscope eventually tears and becomes a regional menace that neighbours must contest.
- **Geometric Door**: open with 4 mages, or 3 with Wizard University, or the Pentagramaticon. Opening it gives 3 VP + a rare enhancement + 2 strain.
- **Hole into the Dark**: enables Delve (3.5).

### 3.8 Arcane enhancements and battle mages (confidence: medium)

- **Arcane enhancements** still work without a mage but add 1 strain to their region. A mage removes the strain. The choice is "spend a mage or carry the risk", not "nothing happens".
- Arcane-favoured nations (Columbra, Hanlin, Kesselmark, Tavaru) need a home circle to avoid being Veil-hazards. See Interfaces.

### 3.9 Intrigue: persistent networks, seven operations, active defence (confidence: high on structure)

Two-sentence rule: *"Spies are planted as agents in a rival nation and stay there. Each operation uses the network and raises Heat; get caught and you lose agents and hand the victim a grievance."*

- **Agents.** A spy pool is still capped at 6 (recruit 3 Gold, max 2 per turn), counting home spies plus placed agents.
  - **Infiltrate** (covert mode, 1 Energy): move 1 spy into a rival's network. Maximum 3 agents per rival.
  - A network of 1 or more gives passive **Intel**: you see that rival's hand size, plan, Veil strain and army strengths (UI hook).
- **Operation** (covert mode, 1 Energy): roll **d6 + 2 × agents in that network** against **d6 + target Security + Heat + difficulty**.
  - **Three bands:** Success (≥ +1; ≥ +5 is Great, doubling the effect), Nothing (−2..0), **Exposed** (≤ −3).
  - Exposed: lose 1 agent (all of them if the margin is −6 or worse), take a Scandal, and **the victim gains a Grievance against you** (casus belli, relation −2).
  - **Heat:** +1 per operation against that rival, decaying −1 per round. Repeating one target gets harder, so you diversify.
- **Operations:**

| Op | Difficulty | Effect |
|---|---|---|
| Steal | +1 | take 2 Gold (Great: 4 Gold, or one **relic**, or an enhancement blueprint) |
| Dossier | 0 | for 3 rounds: +1 edge in battles against them; see their hand. No war needed |
| Incite | +1 | target region: Agitators card in their deck; with a claim, disposition +1 toward you (defection lever) |
| Sabotage | +2 | target region: its good is not produced next ledger, or (Great) destroy its Fort/Rail |
| Seed the Veil | +1 | +2 strain on a target region (deniable magic war) |
| Suborn | +2 | one of their allied circles −1 favour; at 1 you may court it yourself through the network |
| Assassinate (Assassins' Guild only) | +3 | kill an army's Legend/general, or their top estate −1 and they draw a Scandal |

- **Security** (per target region) = 1 + Chancery + Fort/City + army present + capital 2 + Warded 2 + **1 per spy kept at home (max +3)**. Keeping spies home is a real defence choice, replacing passive `spies/2`.
- **Counter-intelligence** (covert mode at home, 1 Energy): roll against each foreign network in your realm.
  - Each success expels 1 agent and **names its owner** (Grievance).
  - Secret Police and the Chancery desk add +2.
- **Intelligence VP:** 1 VP for the **first success of each different operation type**, maximum 4. This rewards a varied spy game, not steal-spam. Spymaster award still counts successes.
- **Subvert plan.** Set `subvert_share` to about 0.15, so 1 seat in 6–8 player games. It allows 2 covert plays per turn, starts with 1 agent in each neighbour, and makes Suborn and Seed the Veil cost 0 difficulty.

### 3.10 CPU implications

- `magic_turn` is replaced by valuing Rite cards inside `play_hand`, using the normal Energy competition.
  - Overchannel only if the region's strain + 3 is below Threshold, or the circle is Devoted.
  - Value Ward/Exorcise as `max(0, strain − Threshold + 2) × 2`.
- Rift response: any army with strength ≥ 1.3× the Horror within 2 moves targets the Rift. Planners treat a Rift as a neutral war target worth 1 VP + 2 Renown.
- Expedition: pick the reach by plan (explore prefers Survey on rumours). The encounter pick uses existing card valuation, and skips priced cards when issues ≥ 3.
- Covert: per rival, value = op value × P(success), minus Heat and exposure cost × Grievance weight. Explicit valuation hooks:
  - Dossier: war plan, or a neighbour with army > 0.8× yours.
  - Sabotage: rival on a key good.
  - Incite: claim present.
  - Seed the Veil: rival strain ≥ Threshold − 2.
  - Steal: flat 2.
  - Plus an **unused-op bonus of +1.5** until that Intelligence VP is earned.
- Counter-intel when foreign agents ≥ 2. Under Sisterhood or Scry the CPU knows the exact count; otherwise it estimates from rivals' spy pools.

## 4. Interfaces

- **Cards/Energy (core).** New card prefixes: `M:` (Rite cards, Retain), `X:` (relics, Retain), Fey Debt as an issue-like dead card. New region modes: `court`, `infiltrate`, `operation`, `counterintel`. Remove the free commands `court` and `rite`.
- **Economy.** Consumes Luxuries (Fey Debt repayment, some demands), Grain/Gold (expeditions). Gives Blight, Smuggle (ignores blockade) and Sabotage (no production). **The Economy designer should treat "a region produces nothing next ledger" as a shared status.**
- **Military.**
  - Needs a neutral **Horror** army type (strength 3→6, no upkeep, attacks the weakest adjacent region every 2 rounds).
  - Needs a "may enter a Rift region without war" exception.
  - Uses one-round battle **edge** modifiers (Battle Magic, Dossier, Ward) and the Fort tier −1 from Sap the Walls.
  - **Ask for the generic roster:** one **Battle Mage** unit (needs 1 mage to muster, +1 edge vs Horrors and Forts, 1 strain per battle), and the "banish" trait on one line-infantry variant. Remove Onmyoji as a mage-unit special unless the nations designer keeps it as a flavour skin.
- **Growth/map.** Rumour markers, Chart (settle −1 Works), visible per-region strain, Rift region status (Unrest, no yield), the Itinerant pact via envoy, Fey Mist (lose a move), Tempest (sea zone blocks).
- **Diplomacy/war.** **Grievance** from an Exposed spy or a counter-intel catch = casus belli + relation −2. Also Horror spillover anger.
- **Society/petitions.** Circle demand renewal runs on the petition beat (every 4 rounds). Academy petition "expedition" counts Discovery (unchanged). Chancery petition "covert" counts successes.
- **Scoring — ⚠ touches VP totals.**
  - New **Arcana** track merges Relics + Landmarks + Rift closing:

    | Source | VP |
    |---|---|
    | Relic held at end | 2 each |
    | Landmark held at end | 1 each |
    | Ruins, taken once | 1 |
    | Door opened | 3 |
    | Rift closed | 1 each |

  - **Fey Debt held at end:** −1 each.
  - **Intelligence:** first success per op type, maximum 4.
  - Current Relics + Landmarks + Intelligence ≈ 4.3 VP/game across the table. The target is **8–10 (≈8% of ~111)**, so other tracks should give up about 5. Petitions/Awards are the obvious donors. Keep the Arcane Patronage, Curiosities, Spymaster and Explorers' Society awards. Curiosities counts relics held + Legends.
- **Nations.**
  - Arcane-favoured nations (Columbra, Hanlin, Kesselmark, Tavaru) should get a guaranteed circle rumour in or next to their start, or a start Ward. Otherwise arcane enhancements become strain bombs.
  - Spy-favoured nations (Hanlin, Pashar, Vantaro, Vellaine) start with 1 agent in a neighbour.
  - Ambara's Synod Wardens become the "banish" model.
- **Wonders.**
  - Mirror of the Fey Court: Fey Court changes (3.4).
  - Great Orrery: also reveals all rumours and shows next round's Veil state.
  - Philosopher's Foundry: may hook into Transmute. The build designer owns this.

## 5. Offsets

- **Magic (optional side path, medium offset).**
  - A non-mage nation is not locked out of the Veil fight: it closes Rifts with armies (which earns VP), uses Clerics-free wards (Ancient Wall, banish units), and benefits from a magic-heavy neighbour's Rifts being a war target.
  - War rites give at most +1/+2 edge for one round, matching a war measure or Drill, so non-casters compensate with Forts, terrain and generals.
- **Veil (core, touches everyone).** Defend by watching neighbours' strain (it is public), garrisoning borders next to high-strain regions, counter-intel against Seed the Veil, and Grievance-backed war on reckless casters.
- **Fey Court (optional).** Simply never bargain. The cost is only the missed tempo.
- **Exploration (optional, but the explore plan's engine).** Non-explorers settle uncharted land at normal cost and can still conquer charted, circle-rich regions.
- **Relics/landmarks.** Contest them on the map, or steal relics with spies.
- **Intrigue (optional attack, universal defence).**
  - Every nation can defend: home spies, garrisons, Forts, Chancery and counter-intel.
  - Grievances make spying against an armed neighbour dangerous.
  - Heat caps any spammer at about 1 good operation per rival per round.

## 6. Risks and open questions

- **Rift frequency** (medium confidence). Target 1.5–3 Rifts/game at 4 seats. If it goes above 4, raise the Calm Threshold to 6. If it is below 1, drop the Thin boundary to 12. A Horror strength of 3 must lose to a typical round-6 army.
- **Rite cards in the deck** can be too rare for 4-circle players. Possible fix: a Devoted circle adds a second copy.
- **Free entry to foreign Rifts** could be abused as an invasion staging point. Proposed limit: the army must leave the region the round after the Horror dies.
- **Network Intel UI** needs a clear hand-size/plan reveal panel. Without it Dossier/Intel are invisible.
- **Grievance** depends on the diplomacy/peace redesign having a casus-belli concept. If none exists, fall back to relation −3 + estate anger.
- **Assassinate/Seed the Veil** may feel griefy in free-for-all play. Exposure risk plus Heat should cap them; watch the stats for "seeded" Rifts above 1/game.
- **VP budget.** Arcana + Intelligence can reach about 10 VP/game. The scoring owner must confirm where the budget comes from.
- **Cuts.** These rites are deleted or merged: transmute stays, foresee, liminal, vision, skyscout, blast, ballistics, storm reshaped, hex → Seed the Veil + Blight. This breaks the current `MIL_RITES` and the CPU `pref` tables. Rewrite them, do not patch them.

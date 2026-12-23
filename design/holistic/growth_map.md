# Growth, Map & Diplomacy — holistic proposal

Owner: growth / map / diplomacy designer. Confidence is marked per item: **[H]** high, **[M]** medium, **[L]** low.

---

## 1. Current state

**Growth: six ways to gain land, all of them aimed at the same pool of free wild land**
- **Expand** (`rules.gd expand`): a region-card play mode. It costs Works = 2 + 0.3×land, halved with territories, plus terrain extra (`terrain.gd expand_extra`, ×0.5), and you can do it up to 3× per turn. It is the default growth verb: about 22 per game (4 seats).
- **Organic growth** (`organic_growth`): a dice roll each round, chance = 0.3 × spare Grain (cap 0.6). It takes 2 territories next to a content tier-2+ region and costs 1 Grain. About 4.5 per game. The player makes no decision.
- **Army claims** (`military.gd army_claims`): an army that stays in wild land for a round claims it (Restless; 2-round cooldown). About 4.6 per game.
- **Voyages** (`launch_voyage`, `voyages_round`): cost 3 + 0.5/leg Gold, 3 Works and 1 Grain; one in flight at a time. On landing you take the target plus a neighbour. About 6.6 launched and 5.9 landed per game. An Expedition can also turn up a colony at random (`colony_encounter`, 0.35 per game).
- **Annexing a city-state** (`society.gd try_annex`): needs an alliance at relations 7+, held 2 rounds, then relations 8 and 3 + 2/region Gold. About 0.6–0.7 per game, almost none before round 8.
- **Conquest**: 7–14 per game.

**Overseas** (`overseas`, `link`, `ship_mult`, `economy.gd overseas_upkeep`): any land not joined to the capital overland is overseas. Goods lose 8% per sea leg (at least 40% arrive), needs cost +10% per leg, and upkeep is 0.35/region + 0.75/cluster. Unpaid or unsafe regions are cut off. Stats: **~90 goods lost per game** to leg loss, **20–29 cut-off region-rounds**, of which half come from unpaid upkeep.

**Loyalty** is spread across five fields: `lean`, `disp` (disposition, ×0.9 decay each round), `restless`, `unrest` (riots after 3 rounds) and `check_defection`. A defection needs all of the following at once: unrest, no army present, an adjacent nation not at war with the owner, and disposition ≥ 3 (+1 with a claim). Disposition comes only from cultural pull (0.1 per wonder or cultural region, at most 0.5 per round) and covert actions. Result: **2–3 new unrest per game, 1–1.5 riots, 0.03 defections.**

**City-states and minors**: relations start at 4. The Envoy play mode adds +1. At 6 you get a random offer every 4 rounds (trade deal / mercenaries / quest); at 7 you ally and draft an enhancement; at 8 you can annex. Stats: envoy plays 1.8 per game, alliances 0.8, quests 0.3 (0.3 VP), mercenaries 0.04. Kingdom, militarist and great-power land sits behind a **CPU-only gate**: only the war plan may attack it early (`cpu.gd` ~701).

**Relations between nations** (1–10, start 5) only feed casus belli (`military.gd reason`), the war-declaration penalty and Brain memory. There are no pacts and no alliances, and nothing deters an attack.

**Contact** (`contact_round`) only records when two nations first meet. No rule uses it.

**Land VP**: Dominion pays 1 VP at each of 12/15/18/22/26 land-points, with overseas land counting 1.5 → **7.4 VP per game across 4 nations**. The awards Greatest Dominion, Colonial Empire and Explorers' Society are drawn at random.

**Explore plan**: holds the most land (≈13.5 at round 12 vs 11.6 for build), but wins about 0.75× its fair share. It is also the war plan's favourite victim (explore–war war pairs 1.98 per game, the highest).

## 2. Problems (scored against the six criteria)

| Mechanic | Interesting | Impactful | Comprehensible | Decision space | Offsettable | Integrated |
|---|---|---|---|---|---|---|
| Expand | ✗ autopilot | ✓ | ✓ | ✗ (one verb, one resource) | ✓ | ✓ |
| Organic growth | ✗ dice | low | ✗ hidden % | ✗ | n/a | weak |
| Army claims | ✗ | low | ✗ hidden cooldown | ✗ | ✓ | weak |
| Voyages | ✓ | medium | ✓ | medium | ✓ | ✓ |
| Overseas logistics | ✗ slow tax | **negative** (≈90 goods) | ✗ formula soup | ✗ | ✗ explorers just bleed | ✓ |
| Loyalty / defection | ✗ | **none** | ✗ five fields | ✗ | trivially | ✗ |
| City-states | ✗ random offer | ≈0 | medium | ✗ | n/a | ✗ side minigame |
| Neutral kingdoms | ✗ | war plan only | hidden CPU gate | ✗ | ✗ | ✗ |
| Nation relations | ✗ invisible | low | ✗ | ✗ | ✗ no deterrence | ✗ |
| Dominion | ✗ end-of-game threshold | low | ✓ | ✗ | ✓ | ✓ |

**Root causes**
1. All four growth paths draw on the same resource (wild land) and pay out the same thing (a region), so the cheapest path wins (Expand).
2. Overseas land, which is what explorers do, is taxed instead of rewarded.
3. Loyalty has no source of pressure that a rival controls, so no rival is ever a threat to your provinces.
4. Diplomacy has no verbs, so the only way one nation can act on another is war.

## 3. Proposal

### 3.1 Four growth verbs, each with its own cost, reward and rival **[H]**

| Verb | Pays with | Gets | Contested by |
|---|---|---|---|
| **Settle** | Works (+ Grain surplus) | adjacent wild land, home continent | neighbours racing for the same frontier |
| **Sail** | Gold + Works + Grain, delay | far-shore land (richer) + **Charters** | other sailors, navies (blockade) |
| **Sway** | Influence plays + Gold | city-states, minor kingdoms, Restless foreign regions | rival envoys, garrisons |
| **Conquer** | armies, Energy, war cost | anything held | defenders, alliances, loyalty backlash |

**Settle** (merges Expand, Organic growth and Army claims)
- Expand stays as is: Works = 2 + 0.3×land, ×0.5 with territories. Terrain extra becomes a flat, visible number: plains/steppe/urban +0, forest/hills +1, marsh/jungle/mountains +2.
- **Cut Organic growth.** In its place comes **Homesteaders**: at round end, if Grain surplus ≥ 3 after the ledger, you get one Homestead token (hold at most 2). A token pays 2 Works of an Expand, or pays a whole Expand if the target touches one of your tier-2+ content regions. The player gets the token reliably and chooses the target.
- **Cut Army claims as their own rule.** In its place comes the **Escort**: an army standing in a wild region lets you Expand into it even when it isn't adjacent to your land, and the Works cost drops by 1. The land starts Restless (the current claim penalty). This is how war-plan nations grow without armies being a second, free settle verb.
- **Contested frontier.** When two nations border the same wild region, the first Expand there takes territories under the current territories rules. A nation holding a majority of a region's territories can play **Buy-out**: 1 Energy + 2 Gold per minority territory. The minority holder can refuse; refusing makes those territories lean toward the majority holder (see 3.3). The result is a peaceful but real squeeze.

**Sail** (voyages with simpler logistics, and an identity)
- Costs stay: 3 + 0.5/leg Gold, 3 Works, 1 Grain, arrival in 1 + legs/3 rounds. In-flight limit 1, or 2 with the explore plan or the `voyages` perk.
- **Far Coasts.** Worldgen groups far-shore regions into named coasts, 1 coast per seat (4–8 per map, 3–5 regions each). The **first nation to land on a coast takes its Charter**: +1 VP at game end if it still holds land on that coast, plus one free sea-route slot. The Charter is a new VP source (≈1 per seat per game, see §4). It turns sailing into a visible race, and a Charter can be stolen by taking all of its holder's land on that coast.
- **Overseas logistics rewritten** **[H]**
  - Delete per-leg goods loss and per-leg needs cost (`link`, `ship_mult`, `leg_loss`, `leg_cost`).
  - Overseas regions produce in full.
  - Upkeep: **1 Gold per overseas cluster** per round, no per-region charge.
  - Cut off happens **only** when every sea path is closed by enemy warships at war or by a pirate band of 3+. Unpaid upkeep instead makes the cluster's regions Restless, and gives no output while unpaid.
  - What stays: travel distance sets voyage cost and arrival delay, and armies overseas pay the sea-leg supply surcharge.
  - Net effect: explorers keep ~90 goods per game, a new player can explain the rule in one sentence, and navies matter because blockade is the only cut.
- **Colonial militia.** A cluster of 3+ overseas regions musters one free garrison unit of the roster's cheapest line infantry every 4 rounds (cap 2). This gives explorers some defence that doesn't cost Energy.
- **Expeditions get a place on the map** (to be agreed with arcane/scoring). The play names a sea zone or wild region within reach of your ports or armies, instead of rolling a random encounter. Each sea zone and wild region carries one face-down **Discovery** (a relic, circle, landmark hint, colony site, Charter hint, or the current random table). The first nation to survey it gets the discovery and +2 discovery points. `colony_encounter` is deleted, because colony sites are now places on the map.

**Sway** — see 3.4.

**Conquer** — the military owns the battle rules. This domain changes only (a) loyalty backlash (3.3), (b) alliance deterrence (3.5), and (c) the rules for neutral land (3.4).

### 3.2 Terrain's effect on growth **[M]**
Terrain now sets three visible things, one line each on the region tooltip:
- the Expand surcharge (above);
- the tier cap (marsh stays at tier 1 until the Drainage Act);
- a **Hold** bonus that feeds loyalty: hills, forest and mountains give +1 Hold, a sign that rough country resists outsiders.

The extra-territory loop in `expand` is no longer needed (it currently reduces the number of territories taken until the expansion is affordable). Expand always takes 2 territories (3 with the `settlers` perk) and the cost is shown up front.

### 3.3 Loyalty: one ladder, a rival pulls on it, and it bites **[H]**

Replace `disp`, `restless`, `unrest` and riots with one ladder per region:

**Loyal → Restless → Unrest → (flips or riots)**

Each region still has at most one **Lean**: a nation, a city-state, or none. That is the existing field.

**Strain** — at round end, a region moves one step down the ladder if any of these is true. Each strain is listed on the region's tooltip.
1. Conquered or claimed in the last 3 rounds.
2. Its Lean nation is at war with the owner.
3. Its Lean nation's **Prestige** (Renown, or the score domain's equivalent) exceeds the owner's by 3 or more.
4. The overseas cluster's upkeep is unpaid, or there is famine or unpaid administration (existing hooks).
5. A rival's Sway play or covert *Incite* targeted it this round.

**Relief** — a region moves up one step if:
- no strain applies and an army or garrison stands in it, or
- a Calm card or rite is played on it (Charity, Martial Law, Secret Police, Clergy tier 3 …).

**Hold vs Pull.** A region in Unrest at round end resolves as follows:
- **Hold** = 1 + terrain Hold + (army present ? 2 : 0) + (owner's capital adjacent ? 1 : 0).
- **Pull** of its Lean = 1 + that nation's Influence in the region. Influence comes from Sway plays (decays by 1 per round) and +1 if it holds a Claim.
- If **Pull > Hold**, the region **defects** to its Lean (a nation, or the city-state regains independence). Defection is allowed during war: that is the liberation story.
- Otherwise it **riots**: it falls 1 tier and resets to Restless.

**Lean acquisition** keeps the current sources (conquest → old owner; settling next to a foreigner → 50%). New sources: a refused Buy-out, a Sway play (if the region has no Lean), and Incite (intrigue).

**Targets** (4 seats): 15–25 strain steps per game, 3–5 Unrest, **1–2 defections**. Restless already costs +1 Energy to play the region card. Add: **Unrest regions produce nothing.**

**Why it bites.** The war plan pays a real occupation tax: conquered land carries a Lean back to the loser and needs an army in it or Calm cards. A culture-heavy builder or Sway diplomat can take land without war, and that land is very hard for a militarist to keep.

### 3.4 Sway: city-states, minor kingdoms and influence **[H for city-states, M for kingdoms]**

The **Envoy** play mode (region card, 1 Energy) becomes **Sway**, aimed at one of:
- **(a) a city-state or minor kingdom**: +1 relations, or +2 if you also pay 2 Gold;
- **(b) a foreign region adjacent to your land**: +1 Influence there, and it sets the region's Lean to you if the region has none. Costs the target −1 relations with you;
- **(c) a rival nation you have contact with**: +1 relations, at most once per pair per round (needed for pacts, 3.5).

**Patronage replaces the random CS offers** (`CS_OFFERS` and `cs_offer` are cut, along with the quests).
- Each city-state has one **Patron**: the nation with the highest relations, which must be 6 or more; ties stay with the incumbent. The Patron is shown on the map as a flag.
- The Patron gets a **standing benefit** every round, by type:
  - *Mercantile*: +1 route slot and +1 of its good each round.
  - *Militarist*: may hire its company, 3 Gold for one mercenary unit from the generic roster (military domain picks the unit, 1 per 3 rounds). Its garrison also defends the patron's adjacent regions as an allied stack.
  - *Kingdom / cultural*: +1 Influence in every region adjacent to it, and +1 Prestige each 4 rounds.
- **Rivalry.** Sway from a non-patron also lowers the patron's relations by 1 if the sway pushes the rival within 1 of the patron. City-states become a visible tug-of-war.
- **Annex** works as now (patron for 3 straight rounds, relations 8+, 3 + 2/region Gold) but can happen from round 5. The VP from the old quests (0.3) moves to **Patronage VP: 1 VP per city-state you are Patron of at game end, at most 3**. This replaces the Kingmaker award, which counts the same thing (both would otherwise pay out).
- **Attacking a city-state or minor**: every nation with relations ≥ 6 toward it loses 2 relations with the attacker and gains a *liberation* casus belli for 6 rounds. This is a rule, not a CPU gate.

**Neutral kingdoms and militarists**
- **Delete the CPU gate** in `cpu.gd` ~701, where only the war plan may attack them early. They become ordinary targets with the relations cost above.
- They can also be **Sway**ed: a kingdom whose Patron has held it 4 rounds becomes a **Vassal**. Its regions count 0.5 each for Dominion, its garrison fights for you defensively, and you can annex it later at double the city-state cost.
- So a kingdom can be taken by war (fast, with a loyalty backlash) or by diplomacy (slow, expensive, and a rival can contest it).

**Great powers: the Partition** **[M]**
- Great-power land stays untouchable until a **Collapse** at round 9–11. The round is announced 2 rounds ahead.
- At the Collapse, the great power's regions become Restless neutral provinces with no Lean. Each can be taken by:
  - **conquest** (its garrison is halved);
  - **Sway** (the first nation to reach 3 Influence in a province takes it);
  - **landing** (coastal provinces can be voyage targets).
- This is a mid-game land rush where all four growth verbs meet on the same board, and it refills the free land that runs out late (a known issue: organic growth and claims taper off as free land saturates).

### 3.5 Relations between nations: pacts with teeth **[M]**

Relations are 1–10 and shown on the diplomacy panel. Two pact types; you must have contact first (land border, shared sea zone, or a trade route into them). This gives `contact_round` its use.

**Non-Aggression Pact**
- *Forming*: needs relations ≥ 6; both sides agree (CPU accepts by utility); each pays 1 Energy that turn; lasts 6 rounds.
- *Breaking it* (declaring war while it holds):
  - −3 relations with every nation;
  - the betrayed nation gets +1 to every defence roll for 3 rounds;
  - 2 of the betrayer's regions go Restless (domestic outrage).

**Defensive Alliance**
- *Forming*: needs relations ≥ 8; at most 1 per nation (2 at 6+ seats); upkeep 1 Gold/round each.
- *When an ally is attacked*: the other ally is asked to join.
  - If it joins, it gets an *ally* casus belli and its armies may enter the ally's land (this already exists in `military.gd` "allied ground").
  - If it declines, the alliance ends and the two lose −3 relations with each other.
- *Deterrence*: the CPU war-target score (`brain.gd`) counts the target's ally power at 0.7×.
- *Limits*: alliances can't be formed while at war, and end automatically when the two allies are 1st and 2nd in visible VP at a 4-round check. That stops a two-nation kingmaker bloc.

**Envoy to a nation** = Sway (c) above. Relations also move with trade routes into each other (+1 per 4 rounds) and with covert actions that are discovered (existing).

**Gains for non-war nations**: they can make an attack costly (an alliance), make betrayal costly (a pact), take land without fighting (Sway and Defection), and turn city-states against an aggressor (casus belli).

### 3.6 Dominion and the land VP tracks **[M]**
- **Dominion** milestones move from 12/15/18/22/26 to **8/11/14/17/20/24** (max 6). Overseas land still counts 1.5, Vassal land counts 0.5, and land conquered in the last 3 rounds still doesn't count. Expected per nation: explore ≈ 3.5, war ≈ 3, trade ≈ 2.5, build ≈ 2 (now ≈ 1.85 flat).
- **Charters**: +1 VP each (see 3.1).
- **Patronage**: +1 VP per city-state you are Patron of, max 3. Replaces CS quests and the Kingmaker award.
- The **Greatest Dominion** award becomes redundant with the larger Dominion track; recommend cutting it. **Colonial Empire** stays, now counting Charters×2 + overseas regions.

### 3.7 Nation perks touching this domain (to agree with the nations designer)
| Nation | Perk now | Proposed |
|---|---|---|
| Zaporova | `settlers`: −2 Expand, Levy on settle | Expand takes 3 territories; holds 3 Homestead tokens |
| Tavaru | `voyages` | 2 voyages in flight; Charter landings also give +1 Discovery |
| Pashar | `porte`: +1 envoy every other turn | Sway costs no Gold for +2; its Patron benefits ×1.5 |
| Albis | `neutrality` | Pacts cost it 0 Energy; it can hold 2 alliances |
| Vellaine | `festivals` | +1 Influence in each adjacent foreign region every 3 rounds (a cultural Pull nation) |
| Morwen / Zanjar | `navy` / `sea_yield` | Unchanged; now relevant because blockade is the only cut |

### 3.8 CPU implications
- Growth valuation: score each verb by (land gained + Charter / Patronage VP) per Energy-equivalent. The explore focus adds +2 for Sail and Survey, trade adds +1.5 for Sway on mercantile city-states, build adds +1 for Settle and for Sway on cultural ones.
- New decisions:
  - `pact_offer` / `pact_accept`: accept if relations ≥ 6 and the other nation isn't the leader.
  - `alliance_call`: join if own power ≥ 0.6× the attacker's or the ally is adjacent.
  - `buyout_reply`: accept if Gold is needed.
- Loyalty: the CPU puts an army or a Calm card on Unrest regions where Pull ≥ Hold − 1. The existing `cpu.gd:95` unrest counter feeds this.
- War targeting: penalise targets with allies, and targets whose land carries a Lean to someone else (it will be hard to keep).
- Remove the neutral-kingdom gate. Add a Partition rush routine at the Collapse.

## 4. Interfaces

- **Economy**:
  - overseas output now arrives in full; delete `link`/`ship_mult` leg terms;
  - cluster upkeep is 1 Gold;
  - Unrest regions produce nothing;
  - Mercantile Patron gives +1 route slot;
  - Charters give +1 sea-route slot;
  - Buy-out costs Gold.
  - Expect ≈ +90 goods per game to stay in the economy (mostly explorers). The economy designer may want to absorb this through market or spoilage changes.
- **Military**:
  - blockade (enemy warships at war, or pirate 3+ bands) is the only cut-off;
  - an alliance join lets armies enter allied ground;
  - the betrayal defence bonus (+1 for 3 rounds);
  - a mercenary unit from the generic roster for militarist Patrons;
  - the colonial militia unit (cheapest line infantry);
  - Partition garrisons halved;
  - an Escort army lets you Expand into non-adjacent land;
  - an army present counts +2 Hold.
- **Scoring / society**:
  - **VP changes:** Dominion +~1.2/nation (≈ +5 per table); Charters ≈ +3–4 per table (fewer than one per seat, because coasts are lost and left unclaimed); Patronage ≈ +2 per table; CS quests −0.3; Kingmaker and Greatest Dominion awards cut (≈ −3 to −4 per table).
  - **Net ≈ +6 VP per game.** Request a cut elsewhere (Petitions are the obvious source).
  - Prestige = Renown for strain rule 3.
  - Calm cards and Clergy tier now act on the ladder.
  - The Nobility −1.5 on losing land stays.
- **Arcane / intrigue**:
  - covert *Incite* = +1 Influence and a Lean, the same as Sway (b) but covert;
  - expeditions become map-targeted surveys with face-down Discoveries;
  - circles and landmarks can be placed as Discoveries.
- **Nations**: the perk remaps in 3.7.
- **Map / worldgen**: group far-shore regions into named Far Coasts (one per seat); place Discovery tokens; mark 1 great power per map for the Collapse.

## 5. Offsets (for a nation that doesn't pursue the mechanic)

- **Settle**: everyone does it lightly. A non-settler gains land through conquest, Sway, or the Partition.
- **Sail / Charters**: a landlocked or builder nation can take Charters later by conquering the holder's coast land, or deny them with warships (blockade). The Charter VP is small (≈ 1 per sailor).
- **Sway / Patronage**: a rival patron is countered by out-swaying them, or by attacking the city-state, which costs relations. War-plan nations ignore it and take kingdoms by force.
- **Loyalty**: keep an army in conquered or leaning land, play Calm cards, build Prestige, or avoid taking land that leans elsewhere. Hold terrain helps defenders.
- **Pacts / alliances**: a loner gets no deterrence but pays no Gold or Energy and is never dragged into wars. A war nation counters an alliance by striking the weaker partner first, or by breaking the bloc via the VP-leader rule.
- **Partition**: every plan has a way in (army, Sway, landing). Ignoring it costs only the opportunity.
- **Dominion**: build nations earn Development instead (that track is unchanged).

## 6. Risks and open questions

1. **Defections could snowball** **[M]**. With Pull from culture and Sway, a high-Renown nation could strip a weak neighbour. Mitigations:
   - each region can defect at most once per 6 rounds;
   - a capital and the regions adjacent to it get +1 Hold.
   - Watch for > 3 defections per game.
2. **Alliances in a free-for-all** can turn into kingmaking. The leader rule and the cap of 1 should contain it, but CPUs need a reasonable accept rule. Test that the war plan drops from 1.3× to about 1.0–1.1× and does not crash below 0.9×.
3. **Overseas simplification** removes a whole subsystem. There is a risk explorers overshoot (they already hold the most land). Watch-list: explore 0.75× → target 0.95–1.05×. If it overshoots, raise cluster upkeep to 1.5 before re-adding leg loss.
4. **The Partition** adds a scripted event, which can feel arbitrary. Alternative: the great power collapses when its total garrison falls below half, driven by players.
5. **The Homestead token** is less automatic than organic growth. Check that build and trade nations still reach ~11 land.
6. **Comprehension budget**: Lean / Influence / Hold / Pull is four nouns. The UI must show Hold vs Pull as two numbers on the region tooltip, like a battle preview. If testers find it heavy, drop terrain Hold and keep army + capital only.
7. **Open — Prestige for strain rule 3.** Renown is capped and noisy. The scoring designer may prefer visible VP rank or wonders count.
8. **Open — the Buy-out refusal** could be used to grief. A refusal could cost the refuser the minority territory's output for 2 rounds instead.

# Military: holistic proposal (land, battle, war & peace, navy)

Military designer. Confidence: **H** = high, **M** = medium, **L** = low / needs a sim.

---

## 1. Current state (from code and stats)

**Roster.** There are 8 generic land units (`Military.GENERIC_UNITS`: Levy, Conscripts, Jager, Uhlans, Grenadiers, Cuirassiers, Artillery, Landship). There are also 2 national units per nation (`NATIONAL_LAND`, 28 in all), each a base unit with stat multipliers. Battle Wizards come with a circle, and Giant and Legend come from events. Stats live in `STATS` and costs in `UNIT_DEFS`/`NATIONAL_LAND` as build [Industry, goods, mages], `garrison` (peace upkeep) and `mobil` (war upkeep). **Hardly anyone builds:** about 3 musters per game *in total* across 4 nations (`mustered` 2.9–3.1), against about 12 warships. Armies are the starting 2 Conscripts + Levy, plus card units such as Levy of the Lords, Foundry Contract and Mercenary Band (`units_raised` about 18–21). In practice the 28 national units don't exist: the most common, Condottieri, is mustered 0.5 times per game.

**Battle** (`battle.gd::resolve`). Each round runs fire → shock → morale → rally → pursuit for up to 8 rounds, with frontage set by terrain and cover applied only to the defender. The defender's stance (hold/delay/counter) is picked **by formula** from the HP ratio (`military.gd::attack`). Field works are automatic (1 Gold per round standing still). The CPU attacks only at a power ratio ≥1.5 (`cpu.gd::best_attack`). Result: **13.6 attacker wins to 0.35 defender wins** per game. 56–61% of battles are on open ground, because the CPU never chooses terrain.

**What is fought.** About 14 battles and 14 conquests per game, but only 1.8 wars between nations. Most battles are war-plan armies eating neutral kingdom garrisons (2 Levy or Levy+Conscripts). Only war focus may attack neutral kingdoms before `neutral_open_turn`. `probe_conquests@4` = 4.6, so most of those conquests come in the first 4 rounds.

**War & peace.** Attacking auto-declares war, and a casus belli halves the relation penalty. War score comes from battles (+4, capital +8) and held occupations (+0.5 each). Peace comes from stance sums (`war_stance`, a 10-term formula); humans get a single "seek peace" toggle. Terms are automatic: the winner keeps its occupations or returns them, VP = held + goals_plus (cap 6), and reparations = stance gap × 2 Gold. Wars last about 3 rounds. VP: Conquests held 9.3 and War goals 2.8 per game (Python). Godot stats don't record either; **fix the stat recorder**.

**War measures** (`society.gd::war_measures_round`). Every 2 rounds of war you get 3 cards offered from 3 tiers. War Bonds is half of all picks.

**Raids** happen 0.03–0.07 per game (dead). **Storms**: 0.13. **Landings**: about 0. **Field works**: 7 per game, automatic.

**Navy.** There are 13 ship types. Battles are a summed guns × hp comparison over 4 volleys. Blockades emerge on their own: 1.6 blockaded nation-rounds per game. Sea battles: 3–4 per game, mostly against pirates (4.7 pirates sunk). The Steam Corvette overlaps the Frigate, and the Monitor and Ironclad are gated to turn 10.

## 2. Problems (scored against the six criteria)

| Mechanic | Interesting | Impactful | Comprehensible | Decision space | Offsettable | Integrated |
|---|---|---|---|---|---|---|
| Unit roster | ✗ nobody builds | ✗ | ✗ 40 units, stat multipliers | ✗ "more power" is the only axis | – | ✗ region cards rarely muster |
| Battle | ✗ ratio decides | ✓ | ~ | ✗ defender has no input | ✗ | ~ |
| Neutral conquest | ✗ autopilot | ✓✓ too much | ✓ | ✗ | ✗ war-plan monopoly | ✓ |
| Peace | ✗ formula | ~ | ✗ 10-term formula | ✗ no terms | ~ | ~ |
| War measures | ✗ Bonds dominant | ~ | ✓ | ✗ | – | ✓ estates |
| Raids / sieges / landings | ✗ dead | ✗ | ✓ | ✗ | – | ✗ |
| Navy | ~ pirate hunting | ~ blockades | ✓ | ~ | ✓ | ✓ ledger |
| Supply basket | ✓ | ✓ | ✓ | ✓ | ✓ | ✓✓ **keep** |

Root causes:
1. Units differ only in size, so the right army is always "the biggest".
2. The defender never chooses anything.
3. War has no costs that build up over time, other than supply.
4. Neutral land is a free, risk-free buffet for one plan.

## 3. Proposal

### 3.1 The generic roster: 11 land units, each with one job (H on the concept, M on the numbers)

Design rule: **every unit answers one question**, and every unit has a *keyword* that does one thing in plain words. There are no stat multipliers in the core list.

| Unit | Era | Job (the question it answers) | Keywords |
|---|---|---|---|
| **Militia** | t1 | "How do I defend cheaply without a standing army?" | *Home Guard*: +2 morale on own land, −2 off it; never pays war upkeep at home |
| **Line Infantry** | t1 | "What holds the frontage?" Backbone, all-terrain | – |
| **Light Infantry** | t1 | "How do I fight in forests and mountains, and screen my guns?" | *Rough-trained* (move cost 1 in hills/forest/mountains, +0.1 cover for its side in rough terrain, attacking too) |
| **Light Cavalry** | t1 | "How do I see, raid and pursue?" | *Scout* (reveals the defender's posture, §3.2), *Raider*, +1 MP if the army is all cavalry |
| **Field Artillery** | t1 | "How do I break a line or a wall?" | *Guns* (half fire if short of Steel), *Breach* (+1 siege progress per round), *Heavy* |
| **Marines** | t1 (coastal) | "How do I fight across water and in colonies?" | *Marine* (no landing penalty), *Colonial* (supply distance capped at ×1.2, immune to marsh/jungle attrition) |
| **Guards** | t4 | "What wins the decisive assault or storm?" | *Anchor* (army breaks at 65% losses, not 55%), +1 edge when storming |
| **Heavy Cavalry** | t4 | "What wins on the open plain?" | *Shock* charge; terrain `cav` multiplier applies doubly (great on steppe, useless in forts and jungle) |
| **Engineers** | t4 | "How do I cross rivers, dig in and take forts without bleeding?" | *Sapper* (army ignores river penalty, +1 siege progress, field works up to 3 and free) |
| **Battle Mages** | needs circle | "How do I beat entrenched or Veil enemies?" | *Arcane* (its hits ignore cover and works; banishes beasts and breaches); spends Veil |
| **Landship** | t10 | "What breaks a modern line?" | *Engine* (benched with no Fuel), *Heavy*, can't enter marsh, jungle or mountains |

Stats for `STATS` (existing battle model, unchanged fields), power for `UNITS`, and costs for `UNIT_DEFS`:

| Unit | role | fire | dmg | shock | charge | armor | morale | rng | aoe | power | build [Ind, goods, mages] | garrison | mobil |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Militia | line | 0.6 | 1.0 | 0.8 | 0 | 0 | 4 | 0 | 0 | 1 | [1,{},0] | Grain 3 | Grain 5, Gold 2 |
| Line Infantry | line | 1.2 | 1.2 | 1.0 | 0 | 0 | 6 | 0 | 0 | 3 | [3,{},0] | Gold 3, Grain 5 | Gold 6, Grain 8 |
| Light Infantry | skirm | 1.4 | 1.2 | 0.6 | 0 | 0 | 6 | 1 | 0 | 3 | [3,{},0] | Gold 3, Grain 4 | Gold 6, Grain 6 |
| Light Cavalry | cav | 0.4 | 1.0 | 1.7 | 0.8 | 0 | 7 | 0 | 0 | 3 | [3,{},0] | Gold 3, Grain 7 | Gold 8, Grain 11 |
| Field Artillery | art | 1.1 | 1.7 | 0.3 | 0 | 0 | 5 | 2 | 1 | 4 | [4,{Steel 1},0] | Gold 5, Grain 2 | Gold 10, Grain 4, Steel 6 |
| Marines | line | 1.3 | 1.2 | 1.2 | 0.2 | 0 | 7 | 0 | 0 | 4 | [4,{},0] | Gold 5, Grain 4 | Gold 8, Grain 6 |
| Guards | line | 1.4 | 1.4 | 1.8 | 0.3 | 0.3 | 9 | 0 | 0 | 5 | [5,{},0] | Gold 8, Grain 6 | Gold 14, Grain 10 |
| Heavy Cavalry | cav | 0.2 | 1.0 | 3.0 | 1.0 | 0.5 | 8 | 0 | 0 | 5 | [5,{},0] | Gold 9, Grain 8 | Gold 16, Grain 12 |
| Engineers | skirm | 0.5 | 1.0 | 0.6 | 0 | 0.2 | 6 | 1 | 0 | 2 | [3,{Steel 1},0] | Gold 3, Grain 3 | Gold 6, Grain 5, Steel 2 |
| Battle Mages | skirm | 1.3 | 1.5 | 0.4 | 0 | 0 | 6 | 1 | 1 | 4 | [3,{},2] | Gold 6 | Gold 10 |
| Landship | line | 2.2 | 2.0 | 2.5 | 0.5 | 1.5 | 10 | 1 | 1 | 9 | [9,{Steel 3},0] | Fuel 2, Gold 6 | Fuel 10, Gold 12, Steel 4 |

**Counter web** (what the player is meant to learn):
- **Line Infantry** holds against cavalry in rough ground and loses to artillery in the open.
- **Heavy Cavalry** crushes artillery, Light Infantry and Mages on open ground, and is wasted against forts, works and forests.
- **Artillery** shreds a line holding in the open and walls in a siege, but dies to a cavalry flank and is weak in forest and jungle (`art` 0.5–0.7).
- **Light Infantry** gives cover to its own side and owns rough terrain, but gets ridden down on plains.
- **Mages** delete cover and works but are fragile against shock.
- **Engineers** and **Guards** convert a fort from "impossible" to "a two-round job".
- **Marines** are the only good way across water or into a jungle.
- **Militia** is what a peaceful nation stacks to make itself an unattractive target.

**When you'd build each:**
- **Early game:** Militia plus Line for border insurance, Light Cavalry to claim and raid, Light Infantry if your borders are rough.
- **Mid game:** Guards plus Engineers plus Artillery for wars of conquest, Heavy Cavalry for steppe and plains nations, Marines for colonies and islands.
- **Late game:** Landships for open-ground breakthroughs if you have Fuel.
- **Magic nations:** Mages against forts.

**Muster affinity** (integration with region cards, H). Mustering from a region card whose tag fits costs −1 Industry and doesn't pay the distance surcharge:

| Tag | Units |
|---|---|
| Martial | any |
| Industrial | Artillery, Engineers, Landship |
| Rural | Militia, Line, Cavalry |
| Frontier | Light Infantry, Light Cavalry |
| Maritime | Marines |
| Capital | Guards |
| Academic | Mages |

This turns "where do I raise troops" into a map decision and gives region cards a real muster mode, competing with the sig play.

**Mercenary contract** (replaces Mercenary Band and the city-state mercenaries, M). Any non-Engine unit can be hired with Gold instead of Industry at 2× its Industry cost. Hired units carry the `mutiny` flag: they desert if the front is ≥50% short of Gold. This is how a rich trade nation fields an army without Industry, and why it's fragile.

**Remove:** Levy (becomes Militia), Grenadiers/Cuirassiers/Jager/Uhlans/Conscripts (renamed), Steam Corvette, Packet Schooner (merge into Survey Sloop), Giant and Legend as *units* (they become event cards that give a Guards or Landship-tier unit with the *Arcane* keyword), and all 28 `NATIONAL_LAND` entries as separate units.

**National units become *variants*** (for the nations designer). Each nation gets **one land variant**: a generic unit plus **one** extra keyword or a ±1-Industry cost change, unlocked from t1 even if the base unit is t4. Each maritime nation may also get one ship variant. Examples (folding in today's units):

| Nation | Variant |
|---|---|
| Pashar | Janissaries = Guards + *Drilled* (+0.3 fire), available t1 |
| Tarkhan | Horse Archers = Light Cavalry + *Skirmish* (rng 1) |
| Kesselmark | Foundry Guns = Artillery + *Breach 2* |
| Columbra | Rail Guns = Artillery + rail muster |
| Morwen | Royal Marines = Marines + Guards morale |
| Albis | Free Companies = Line + *Anchor* |
| Novgara | Veche Militia = Militia + armor 0.5 |
| Qolla | Silver Guard = Guards paid in Luxuries, not Gold |
| Ambara | Synod Wardens = Line + *Arcane* (banish only) |
| Zaporova | Cossacks = Light Cavalry + *Colonial* |
| Vantaro | Condottieri = Guards, Gold-only, no mutiny |
| Kaisen | Onmyoji = Mages needing 1 mage |
| Hanlin | Rockets = Artillery, Fuel not Steel, unreliable |
| Vellaine | Balloon Corps = Light Infantry + *Scout* |
| Zanjar | Askari = Line + *Colonial* |
| Tavaru | Tattooed Warriors = Light Infantry + charge 0.6 |

Code: `NATIONAL_LAND` becomes `{base, keyword, cost_delta, era_override}`. `terrain.gd` lists (`MOUNTAIN_TROOPS`, `HEAVY`, `CAV_BASE`) switch to keyword flags. That kills three hard-coded name lists.

### 3.2 Battles: a decision for both sides (H on the concept, M on the numbers)

**Two-sentence rule.** *On your turn you set a **posture** on each army and on each fortified region: Hold, Counter or Withdraw. When you attack, you pick an **approach**: Assault, Flank or Probe. The pairing shifts the battle, as printed on one 3×3 card.*

| Approach ↓ / Posture → | **Hold** (dig in) | **Counter** (meet them in the field) | **Withdraw** (trade space for an army) |
|---|---|---|---|
| **Assault** (full commitment, 8 rounds) | baseline: defender cover ×1, works count | defender loses cover, gets +0.6 morale and +12% edge (as today's "counter") | defender steps back one region intact; attacker takes it, war score +1 only, attacker rests |
| **Flank** (needs cav or Light Inf, or more units than frontage) | defender cover ×0.5, −1 morale to the defender front line | attacker −15% edge (caught strung out) | retreat cut off: defender fights at cover 0 and suffers full pursuit |
| **Probe** (2 rounds, then auto-withdraw) | little blood; attacker learns the defender's power and gets **+1 edge on the next attack here within 2 rounds** | defender +10% edge; attacker withdraws after round 2 | attacker takes the region cheaply (as Assault vs Withdraw) |

Intent: no posture dominates. Hold is the default and beats Probe. Counter beats Flank. Withdraw beats Assault, because it saves your army, but loses to Flank. Flank beats Hold and Withdraw. Probe beats Withdraw and sets up the next turn.

**Hidden information is the lever.** Postures are hidden unless:
- the attacker has a *Scout* unit, **or**
- the attacker holds a spy *dossier* on the defender (intrigue interface), **or**
- the defender has the Engineers' or a fort's "Dug in" badge (Hold, visibly).

With a scout, the attacker may cancel the attack after seeing the posture and get the Energy back.

**Support (reserves).** An army with posture **Support** (a fourth posture with no card cell, H) joins as the *reserve line* of any adjacent own army or region attacked this round. It then loses its own next action. This is how a defender with less total strength turns a local 1.5× into 0.9×. It rewards compact, mutually covering deployment over spreading out.

**Field works.** Today they're automatic. Now they belong to Hold: an army in Hold that didn't move gains +1 works per round (max 2, or 3 with Engineers) for 1 Gold each. Any other posture, or moving, resets works to 0.

**Neutral garrisons**, so the buffet ends (H):
- Garrisons grow by one Line every 5 rounds.
- A neutral kingdom always Holds with Support from its other regions: half of each adjacent sister region's garrison joins.
- Neutral land doesn't Withdraw.

**CPU.**
- **Posture:** Hold by default. Withdraw if the visible threat ratio is ≥2 and the region isn't the capital or a fort. Counter if the ratio is ≤1.1 and morale ≥7. Support if an own army is adjacent to a threatened one.
- **Approach:** Assault by default. Flank if it has cavalry and either sees Hold or has no information. Probe if the ratio is 1.0–1.4 and it has no scout.
- **Attack threshold:** drops from 1.5 to 1.2 for the war focus, because outcomes are less deterministic.
- **Target:** win rate attacker ≈ 60–70% overall, ≈ 50% at 1:1 (M, needs a sim). Watch 1.3–1.6 ratios for "always Flank", and tune the Flank vs Counter penalty.

### 3.3 Sieges, raids, landings (M)

**Siege.** Fort, City, Capital, Fortress City, Old Castle and the Ancient Wall have **Walls** of 2/2/3/3/2/4. Two choices:
- **Invest** (1 Energy, army adjacent, "Besieging" badge): each end of round adds +1 progress, +1 per *Breach* or *Sapper* unit (max +3 per round). The besieged garrison loses 1 hp per unit per round unless a friendly fleet holds an adjacent sea, so the **navy breaks a siege**. When progress ≥ Walls, the terrain is "breached": cover 0.1, no fort morale bonus.
- **Storm** (2 Energy, as today): attack now at full fort penalty, with Guards' +1 edge. Storming is fast and bloody. Investing is cheap and gives the victim 1–3 rounds to send a relief army, which is the defender's decision. War score +1 per round besieged.

**Raid → Pillage** (1 Energy, army with any *Raider* unit, adjacent enemy region at war):
- steal that region's next production (its good, or 2 Gold if none),
- the region turns Restless,
- the victim gains **+1 war weariness**, and the raider gains +1 war score.
- It can't be done twice in a row on the same region.

It becomes the cheap way to *pressure* without conquest, and the core of the Plunder war goal. The victim's counter is Light Cavalry or a Support posture: a raid against a region with an adjacent enemy army in Support triggers a battle instead.

**Landing.** 1 Transport per 4 units; it costs 1 Energy plus the attack. Non-Marines take −1 edge and the defender's Hold gets +0.1 cover on the coast. Landing a Marines-only army is a *Flank* automatically.

### 3.4 War and peace (H on the structure, M on the numbers)

**Declare** (part of the first attack or raid, or a 0-Energy action). You pick a **war goal**, shown to everyone:

| Goal | Casus belli needed? | What wins it | Reward at peace |
|---|---|---|---|
| **Conquest** (name 1–2 regions) | claim or grievance, else +2 Infamy | hold the named regions at peace | keep them; +2 VP War goals each (cap per §4) |
| **Humiliation** | grievance or ally | war score lead ≥6 | +3 VP War goals, loser −2 Renown, 4 Gold reparations |
| **Plunder** | none | war score from raids and battles | each raid's loot, +1 VP per 4 war score (max 2) |
| **Liberation / Defence of an ally** | ally at war, or "liberation" | the enemy is out of the named region or out of the ally's war | +2 VP, +1 relation with the ally and minors |

**War score** (one number per side):
- battle won +2 (+1 if decisive; Withdraw gives the taker +1),
- each enemy region occupied +1 per round (max 3; capital +3),
- each blockaded enemy port +1 per round,
- each siege round or raid +1.

**War weariness** (per nation, 0–10, shown as a gauge, H). It is the missing accumulating cost.
- Rises by:
  - +1 per round at war,
  - +1 per battle lost,
  - +1 per own region occupied,
  - +1 per round the front is short,
  - +1 per enemy raid.
- Falls by −1 per round at peace.
- A **defender in a war it didn't start** ignores the per-round +1 for 3 rounds ("rally round the flag").
- Effects:
  - ≥4: −1 Industry per round.
  - ≥7: the "War Weariness" issue card enters your deck (an estate of your choice −1, a border region Restless).
  - ≥10: you must accept the opponent's next offer that fits within its war score lead.

**Peace = a priced menu, not a formula.** At each end of round after round 2 of a war, the side ahead may offer terms costing ≤ its war score lead. The other side accepts or refuses. Refusing costs nothing except time, and weariness keeps building. White peace can be offered by either side at any time.

| Term | Cost (war score) |
|---|---|
| Cede an occupied region | 4 (capital 8) |
| Reparations, 6 Gold over 3 rounds | 3 |
| Humiliate (+2 VP, loser −2 Renown) | 4 |
| Disarm (loser disbands 2 units in border regions, no Forts built there for 4 rounds) | 3 |
| Release a client city-state | 2 |

Terms matching your declared goal cost 1 less and pay the goal's VP. Terms outside the goal add +1 Infamy. Humans get a peace screen; the CPU offers the best affordable bundle by its goal and accepts when weariness ≥6, or when the terms are ≤ (its weariness − own war score).

**Infamy** (per nation, decays −1 per 3 rounds; needs the Diplomacy/Scoring owner to confirm it's the single relation number, M).
- Gained by: +2 for declaring without a casus belli, +1 per neutral kingdom region conquered, +1 per off-goal term.
- At ≥4 a **Coalition** forms: any nation may declare on you with a free casus belli, with no relation penalty and +2 war score from the start, and neutral kingdoms near you go to Hold+Support.
- At ≥7 minors refuse your envoys.

This is the brake on the war plan's buffet, and peaceful nations' main deterrent.

**Neutral kingdoms are no longer war-plan exclusive.** Anyone may attack them from t4. The war plan's edge becomes its **plan perk**: −1 Industry on all musters, and its first war each game declares with a free casus belli. Non-war plans also get a peaceful path to the same land (interface to growth/diplomacy: envoys to annex, or purchase).

**War measures** (M). They become a **weariness ↔ resources** exchange in three lanes. You're offered one card per lane when weariness first reaches 3, 6 and 9.
- **Money** (War Bonds +6 Gold, then Debt Due *and* +2 weariness at maturity; War Taxes +4 Gold, Merchants −1, +1 weariness).
- **Men** (Conscription Act: Militia and Line −1 Industry, Workers −1; Levée en Masse: 2 free Militia per round for 3 rounds, +2 weariness).
- **Will** (Patriotic Appeal −2 weariness, +1 Renown; Martial Law −3 weariness, Nobility and Merchants −1; Total War: weariness can't trigger the ≥10 forced peace, all non-Army estates −0.4 per round).
- Melt the Bells, Forced Labour, Seize and Nationalize stay in Money and Men. Sell the Colonies stays.

Bonds stops being dominant because its cost now lands on the weariness gauge you're managing.

### 3.5 Navy: 6 generic ships plus fleet missions (M)

| Ship | Era | Job | Build | guns / hull / carry | Keyword |
|---|---|---|---|---|---|
| Survey Sloop | t1 | explore, scout seas | [2] | 0 / 2 / – | *Explorer*, *Scout* |
| Transport | t1 | carry armies | [3] | 0 / 3 / 4 | – |
| Frigate | t1 | escort, hunt pirates, raid commerce | [4] | 1.0 / 3 | *Fast* (may evade a battle line), *Raider* |
| Ship of the Line | t1 | win battles, blockade | [8] | 2.4 / 6 | – |
| Monitor | **t5** | cheap coastal defence, bombard | [5, Steel 2] | 2.2 / 7 | *Coastal* (home or adjacent seas only), *Bombard* +1 siege progress |
| Ironclad | t10 | late battle line | [10, Steel 3] | 3.2 / 9 | *Steam* |

**Fleet missions** (a posture, set on your turn, H):
- **Patrol**: no pirate skim in this sea or adjacent seas; Patrol fleets intercept enemy landings in their sea.
- **Blockade** (at war, next to an enemy port): its routes stop, +1 war score per round, victim +1 weariness per round.
- **Commerce raid** (Frigates only): steals 1 Gold per enemy route crossing the sea each round, and Frigates evade a fight with a stronger fleet on 4+ of a d6.
- **Escort** a Transport or a landing: the landing can only be intercepted by beating the escort first.

**Pirates**: unchanged (they follow the money). Beating a band also gives +1 Renown. The Monitor at t5 is the peaceful nation's answer to blockades.

## 4. Interfaces

- **Economy:**
  - Upkeep stays on the front basket (`front_demand`), unchanged.
  - Mercenaries convert Gold into units.
  - Pillage steals production.
  - Blockade and commerce raids cut routes and Gold.
  - Steel and Fuel demand comes from Artillery, Engineers, Landships, Monitors and Ironclads.
- **Growth / map:**
  - Needs Walls values on region types and improvements.
  - Region tags drive muster affinity.
  - Neutral kingdoms need a peaceful annex path, which I depend on for offsets.
- **Scoring (touches VP):**
  - "War goals" now pays by goal: about 2–3 VP per won war, cap 6 (`war_cap`).
  - "Conquests held" is unchanged (nations only, cap 4×6/seats).
  - Plunder adds up to +2 per war.
  - New, flagged: **+2 VP "Realm defended"** to a defender whose attacker made a white peace or lost its goal. That's about +0.5 VP per game across the table; it can come out of "Long Peace" so the total stays neutral.
  - Expected total military VP is ≈ the same, but shifted from neutral buffets to wars between nations.
- **Society:**
  - War Weariness issue card; Army estate +1 on declaring.
  - Estate costs on war measures.
  - Restless from pillage.
- **Arcane:** Mages (cost 2 mages plus Veil), the *Arcane* keyword for event units, banishing (Wardens variant), and rites for warcraft, ward or blast (blast = +2 siege progress instead of −2 morale).
- **Intrigue:** dossiers reveal postures; a sabotage covert action could add +1 enemy weariness. This gives "steal" a rival.
- **Nations:** one land variant each (table in §3.1) plus the war plan's perk. Perks to rework: `fastness` (becomes +1 Walls on owned forts), `cavalry` (Heavy Cavalry at t1), `navy` (Monitor at t1).
- **Cards:**
  - Mercenary Band and Levy of the Lords become "hire 2 Militia/Line".
  - Foundry Contract stays.
  - Forced March gives +2 MP and lets you attack after marching.
  - Pontoon Bridge becomes the *Sapper* keyword for 1 turn.
  - New Army-estate card **Dispositions**: re-set all postures, then draw 1.

## 5. Offsets (how a non-pursuer competes or defends)

| Mechanic | Offset |
|---|---|
| Field armies | Militia (1 Industry, Home Guard) plus Hold plus Support makes attacking cost real war score and weariness; Forts with Walls make conquest a multi-round investment |
| Conquest of neutrals | Non-war plans get the same land peacefully (diplomacy/growth); Infamy coalitions punish buffets |
| Being attacked | Rally round the flag; the "Realm defended" VP; free casus belli for third parties; the Withdraw posture saves your army; the ≥10 forced peace caps the damage |
| Navy / blockade | Monitor at t5 (coastal, cheap); overland routes; Patrol a single sea |
| Raids | One Light Cavalry or a Support army next door turns a raid into a battle |
| Sieges | A friendly fleet resupplies; a relief army; Engineers-free Walls 3+ buy 2–3 rounds |
| Magic units | Ordinary units still win in the open; Mages die to shock |

## 6. Risks and open questions

- **Numbers are unsimulated (M/L).** The 3×3 table needs a 300-battle sweep per cell at ratios 0.8/1.0/1.3/1.6/2.0. The target is no cell with >80% one-sided results at 1:1, and each posture best against at least one approach.
- **The CPU must use postures well**, or humans will farm it. Ship it with the simple heuristic, then give the brain layer "reads" (Probe → Assault).
- **Too many badges?** Posture, approach, Walls and weariness are four new visible numbers. In exchange we cut stance formulas, automatic works, 28 national units, Steam Corvette, Packet Schooner and the 10-term peace formula. Net complexity is ≈ even, and everything new is visible and printed on cards.
- **Musters may still not happen** if Industry is too tight. Muster affinity and mercenaries help; the economy designer should check that Industry per round (about 4–8) affords one unit every 2 rounds.
- **Infamy vs existing relations.** If the diplomacy owner prefers it, Infamy could be implemented as "relations −X with everyone". I prefer a single visible number (M).
- **Wars between nations may drop further** once neutrals stop being free. The intended fix is that war goals plus priced terms make a short limited war (Plunder, a 1-region Conquest) attractive. Watch `wars_declared` and the war plan's win share (target 1.0–1.15×).
- **Godot stats don't record `vp_War goals` or `vp_Conquests held`**, nor battle results. Add these before tuning.

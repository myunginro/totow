# Scoring & Society — holistic proposal

Author: scoring/society designer. Scope: the whole VP structure, estates, petitions, awards, issues, policies and the end-game race.
Overall confidence: **medium-high** on structure, **medium** on numbers (set as starting values for one tuning batch).

---

## 1. Current state

**VP sources** (python reference, 4 seats, 111 VP per game, ≈28 per nation):

| Source | VP/nation | Share | Where | How it scores |
|---|---|---|---|---|
| Petitions | 7.4 | 27% | `society.petitions_round` | every 2 rounds a *random* estate asks for one of 9 kinds (+1–2 over a baseline in 4 rounds); 1 VP, or 2 if "hard" |
| Awards | 5.5 | 20% | `rules.final_scoring`, `award_value` | 4 of 16 drawn at random, mostly hidden (1 known, another revealed every 4 rounds); [4,2] at ≤4 seats |
| Conquests held | 2.3 | 8% | `military.credit_conquests` | rival region held 3 rounds, cap 6 at 4 seats |
| Imports | 2.3 | 8% | `economy.open_route` | new import category, cap 3 |
| Dominion | 1.9 | 7% | `final_scoring` | land milestones 12/15/18/22/26, end only |
| Enhancements | 1.75 | 6% | `_apply_enhancement` | 1 per 3, cap 4 |
| Trade network / Wonders / Development | 1.3 / 1.3 / 1.2 | 4–5% each | economy, final_scoring | routes 3/5/7; 2 VP per wonder; dev 4/7/11/15/20 (end only) |
| War goals, Concessions | 0.7 / 0.6 | ≈2% each | `military.make_peace`, `economy.concession_vp` | |
| Landmarks, Intelligence, Capstones, Relics, CS quests | 0.4 / 0.36 / 0.36 / 0.3 / 0.06 | ≈6% together | magic, intrigue, society | |

**Estates** (`society.estates_round`): 5 per nation, each with two hidden floats: *mood* (`est`, decays ×0.85 each round, nudged by a dozen
0.15–0.5 triggers) and *standing* (`stand`, a running total of positive mood). Standing 4/10/28 unlocks tier 1 (a card), tier 2
(an enhancement), tier 3 (1 VP, 4th Energy, a passive). The happiest estate offers 1 of 3 cards every 2 rounds (31 offers/game). Mood < −1.5
adds an issue (0.9/game).
**Issues**: curse cards in the deck (15/game). Most only bite if held at the end of turn (−0.5 Workers mood, −1 morale, −1 Gold, +1 card cost);
none can be played except Debt Due. Cures: Renown 3, Clergy t3, some cards.
**Policies**: 9 permanent "exhaust" cards, mostly storage (+3 Grain…); 4.8 per game.

**Stats evidence**: petitions met 22.4 of 30 issued (75%), lapsed ones cost nothing but mood; tree tiers 15 / 5 / 1.4 per game and *every*
capstone is Merchants (routes add +1 standing each, plus 0.2 per route per round); renown_estate 1.7, renown_cure 3.4.
The CPU never looks at petitions, awards (`known_awards`), or estates except to pick the offered card (`cpu.decide` "estate_card").

**Bugs/quirks found**
- `military.gd` calls `p.add_vp` directly for *Conquests held* and *War goals*, so `stats_godot_4seat.json` has no `vp_Conquests held` /
  `vp_War goals`: the Godot VP table undercounts war by ~12 VP/game. Route through `rules.vp`.
- Chancery gives +1 spy every 3 rounds just by being in the estate list (`end_round`), with no tier check.
- Petition kinds "calm" (need 0), "peace" (3 rounds without war) and "regions +2 in 4 rounds" (≈22 expansions per game) are met by default
  play. That explains why petitions are flat across plans.
- The Mobilization issue has no bite and no cure; it is pure deck clog until demobilisation.

## 2. Problems (✗ fails · ~ partial · ✓ ok)

| Mechanic | Interesting | Impactful | Comprehensible | Decision space | Offsettable | Integrated |
|---|---|---|---|---|---|---|
| Petitions | ✗ random, auto-met | ✓ too much (27%) | ~ | ✗ no choice | ✗ everyone gets the same | ~ |
| Awards | ~ | ✓ | ✗ hidden, 16 variants | ~ size proxies (Dominion, Grand Towns, Contented) | ~ | ✓ |
| Estates (mood/standing/tiers) | ✗ | ✗ tiers rarely change play | ✗ two hidden decaying floats | ✗ | n/a | ~ card offers only |
| Capstones | ✗ | ✗ 0.36 VP | ✗ | ✗ Merchants only | – | ✗ |
| Issues | ✗ dead cards | ~ | ✓ | ✗ hold or pay Renown | ✓ | ~ |
| Policies | ✗ storage passives | ✗ | ✓ | ✗ | – | ~ |
| Explore VP (Relics + Landmarks + CS quests) | ~ lottery | ✗ 0.8 VP per nation | ✓ | ✗ | – | ✗ |
| Imports / Trade network / Concessions | ~ | ~ | ~ three tracks for one plan | ~ | ✓ | ✓ |
| Intelligence | ~ | ✗ 0.36 VP | ✓ | ~ | ✓ | ~ |
| End-game race | – | – | ✗ ~45% of VP scored at the end, half of it hidden | – | – | – |

The plan-neutral share (Petitions + Awards + Dominion) is 54%. The explore plan has almost no VP engine of its own, which goes a long way to
explaining its 0.75× win rate.

## 3. Proposal

### 3.1 VP architecture: four Ledgers + Charter + Society + Awards

**Rule (two sentences):** *Every nation scores on four public Ledgers (Conquest, Commerce, Works, Discovery). Your plan's Ledger is your
**Charter**: reaching 3, 6 and 9 points on it pays +2 VP each.*

All Ledger and Charter VP is scored **live**, when earned. Only Dominion, Awards, Loyal Estates and Debts are scored at the end, so about 75% of
VP is visible during play (today it is about 55%).

| Ledger | Earned by (each item 1 VP unless stated) | Cap | Replaces |
|---|---|---|---|
| **Conquest** | rival region held 3 rounds; **+2 per Dictated Peace** (win a war holding ≥1 occupied region and choose "honours" as a peace term); **Liberation**: retake your own lost region (+1) | 6 held (×6/seats), 2 peaces | Conquests held, War goals |
| **Commerce** | route milestones 3/5/7; new import category (cap 2); concession matured 4 rounds (cap 3) | ≈8 | Imports, Trade network, Concessions |
| **Works** | Development milestones 4/7/11/15/20 (now live); 1 per 3 enhancements (cap 4); **Wonder 3 VP** (was 2) | ≈12 | Development, Enhancements, Wonders |
| **Discovery** | Discovery milestones 4/8/12/16/20; Relic finds 1–2; first to activate each Landmark +2 (the Door stays 3) | ≈10 | Relics, Landmarks, CS quests |

**Discovery points** (needs the growth/arcane domains): expedition +2 (as now), voyage landed +2, circle found +1, landmark revealed +2,
new overseas region +1. Relic chance on an expedition rises from 6% to 12%. This gives explore a real engine.

**Charter steps** use the same thresholds (3/6/9) for every plan. A war nation that sits on 7 Conquest points has 7 + 4 = 11 VP from its plan.
A non-war nation that picks up 2 conquests opportunistically gets 2 VP. The bonus rewards *commitment*, not just activity.

**Subvert overlay** (hidden spy role): **Dossiers.** A subvert nation scores 1 VP per successful operation against a rival nation, cap 5;
an operation against the *current VP leader* scores double. Other nations keep 1 VP per 2 successful operations, cap 2. This replaces
Intelligence and adds an anti-leader brake.

**Dominion** (all nations, end of game): milestones 12/15/18/22/26 as now. It is the generic 4X spine, kept small.
**Debts** (end of game): each unpaid Debt Due is −2 VP.

**Cut**: Capstones (replaced by Ministers), City-state quest VP (a quest now pays +2 Discovery and +2 relation), the Greatest Dominion,
Conquests, Grand Towns and Curiosities awards (they duplicate Ledgers).

### 3.2 Awards: public, one per family

There are 5 awards each game, **all face-up from round 1** with a live leader marker. One is drawn from each family:

| Family | Awards (draw 1) |
|---|---|
| War | Glory (battles won) · Grand Army (HP fielded at end: armed deterrence, viable without conquering) |
| Trade | Merchant Princes (routes) · Colonial Empire (2×overseas regions + sea routes) |
| Build | Workshop of the World (Industrial levels + 2/City) · Patron of the Arts (Cultural levels + 2/wonder) |
| Explore | Explorers' Society (Discovery + 2/relic) · Arcane Patronage (2/allied circle + revealed circles) |
| Society | Contented Realm (content regions only) · Long Peace · Kingmaker · Spymaster |

Values: [3,1] at 4 seats, [4,2,1] at 5–6 seats, [4,2,1,1] at 7–8 seats. That is ≈4.5–5.8 VP per nation. Ties split as now.
Every plan has "its" award to contest, and nations on the same plan collide. The Society award is everyone's swing award.
Cut `known_awards` and the reveal cadence: hidden awards hurt readability more than they add bluff. (Confidence: medium. A variant keeps
1 private award per player, worth [2], as a secret objective.)

### 3.3 Estates: Favour, the Diet, Ministers

**Rule:** *Each of your 5 estates has a Favour of 0–6 (start 3; the nation's "pillar" estate starts at 4). Favour changes only at the
Diet, through petitions, laws and war measures. There is no decay and no hidden standing.*

**The Diet** happens at rounds 3, 6, 9, 12 and 15. This is the single society beat:
1. **Agendas.** Each estate checks its one-line Wish (+1) and Grievance (−1) since the last Diet (table below).
2. **Laws.** Each active Law moves its supporter +1 and its opponent −1.
3. **Audience.** The two estates that waited longest come forward. Each offers a **Petition** and a **Gift** (1 of 2 cards from its
   `ESTATE_CARDS` list). You **Champion** one: you take its gift and its petition, and it gains +1. The other is **Snubbed** (−1). You can
   still take the snubbed petition as a *Promise* (no gift). **Spend 2 Renown to champion both.** This is a real Renown sink.
4. **Disaffection.** An estate at 0 adds its issue card (`ESTATE_ISSUE`) and offers nothing at the Diet.

**Petitions** are due by the next Diet and score 1 VP (+1 if that estate is your Minister). The estate gains +2 if you meet the petition and
loses −1 if it lapses. Every petition asks for something you would *not* do by default:

| Estate | Petitions (Diet draws 1 of 3, scaled by round) | Wish (+1) / Grievance (−1) |
|---|---|---|
| Army | win a battle · hold an army of 6+ units · deliver 2 Steel | at war or won a battle / no army of 4+ |
| Nobility | gain 2 regions by conquest or claim · a Rural region to Level 3 · deliver 2 Luxuries | gained land / lost a region |
| Merchants | open a route · mature a concession · deliver 2 Luxuries | opened a route / declared war |
| Industrialists | level up 2 Industrial regions · build a rail · deliver 2 Fuel | Industrial level-up / Strike unresolved |
| Workers | deliver 3 Grain · play no war measure · resolve an issue | nobody hungry / a war measure played |
| Clergy | fund a wonder by 4 · calm 2 unrest · no new war | at peace / allied a circle |
| Academy | land an expedition or voyage · ally a circle · deliver 1 Luxury + 1 Fuel | Discovery +2 / none |
| Crown | gain 3 Renown · ally or annex a city-state · Capital to Level 3 | no unrest / any unrest |
| Admiralty | open a sea route · sink a ship · deliver 2 Steel | sea route or ship built / blockaded |
| Chancery | succeed at a covert op · catch a spy · purge an issue | covert success / spy caught |

**Ministers.** At Favour ≥5 you may appoint an estate as Minister at the Diet (one seat; a second seat with 4 Cities). Appointment costs
**−1 Favour to every other estate** (jealousy). Your *first* Minister grants the 4th Energy, as the old Ministry capstone did. A Minister's
petitions pay +1 VP. Dismissal is free at a Diet and costs that estate −2. The first time an estate reaches 5, it endows an enhancement
(the old tier 2). Minister powers reuse the existing tier-3 hooks (`p.t(e) >= 3` → `p.minister.has(e)`):

Army +1 morale for all armies and −1 Gold on the first muster each round · Merchants +1 route slot · Industrialists +1 Works per Industrial
region · Workers +2 Works per turn · Clergy purges 1 issue every 3 rounds · Academy +1 draw · Nobility expand costs −1, +1 Renown every 2
rounds · Crown +1 Law slot and calm 1 region at each Diet · Admiralty +1 sea-route slot, ships −1 Gold · Chancery +1 spy every 3 rounds
(remove the unconditional grant).

**Loyal Estates** (end of game): +1 VP per estate at Favour ≥5, −1 per estate at 0.

**Gifts vs today's offers.** There are 5 gifts per nation per game, plus a Promise or a double-champion. Today there are 7.75 offers per
nation. This is a card-flow cut; see Interfaces.

### 3.4 Laws (replace Policies)

There are 3 Law slots. Enacting a Law costs 1 Energy (it is played from the deck, as now). Repealing one costs 1 Energy. Every Law has a
permanent effect, a **supporter** and an **opponent**, and Laws in the same row are exclusive:

| Law | Effect | + / − |
|---|---|---|
| Granary Act | +3 Grain storage; Bread Riots can be resolved with 1 Grain | Workers / Merchants |
| Bonded Warehouses | +1 storage for every good; +1 export | Merchants / Workers |
| Free Trade ⟷ Protection | +1 Gold per route ⟷ Steel/Fuel sell +1 | Merchants/Industrialists ⟷ reverse |
| Factory Act | +1 Works per Industrial region, Strikes can't occur | Workers / Industrialists |
| Conscription Act | muster −1 Gold, Levy units +1 HP | Army / Workers |
| Concordat ⟷ Academic Freedom | purge 1 issue per Diet ⟷ +1 Discovery per expedition | Clergy/Academy ⟷ reverse |
| Drainage Act | marsh expansions cost as plains | Nobility / Clergy |
| Strategic Reserve / Mathematics of Artillery | as now | Army / Merchants |
| Total War, Nationalized Foundries | war measures, as now | Army / Industrialists, Merchants |

Laws create the long arc of internal politics: you are building a coalition. A Law kept for 4 Diets pushes its opponent by −4, so you must
champion that opponent, appoint it, or accept the issue it will bring.

### 3.5 Issues: every issue card can be played

**Rule:** *Every issue card can be played to **Resolve** it (pay its cost; exhaust; +1 to its estate). If it sits in your hand at end of
turn, it **Bites**.*

| Issue | Resolve | Bite (held at end of turn) |
|---|---|---|
| Bread Riots | 1 E + 2 Grain | Workers −1 and a region gains unrest |
| Strike | 1 E + 3 Gold (Workers +1) **or** 1 E with an army in an Industrial region (Industrialists +1, Workers −2) | Industrial region cards cost +1 |
| Mutiny | 1 E + 2 Gold, **or** disband 1 unit | armies −1 morale |
| Scandal | 3 Renown, **or** dismiss your Minister | envoy/invest/covert cost +1; −1 VP if held at game end |
| Nationalist Surge (retain) | grant autonomy: release a conquered region (exhaust) | a conquered region becomes restless |
| Agitators | 1 E + 1 spy | the named region gains unrest |
| Debt Due (retain) | 0 E + 3 Gold | −2 VP at game end |
| Mobilization | 0 E: +1 morale to an army, then exhaust (any demobilised copy is removed) | none (clog only) |

Magic issues (Hex, Fey Debt, Magical Incident, Demonic Breach) should use the same Resolve/Bite format (arcane domain).
The `renown_cure` (3 Renown) stays as a universal fallback.
Target is 3–5 issues per nation per game: they should be a cost of choices (snubs, laws, war measures, war), not background noise.

### 3.6 Target VP budget (4 seats, per nation, typical game)

| Source | War | Trade | Build | Explore | Avg | Share | Timing |
|---|---|---|---|---|---|---|---|
| Conquest Ledger | **7.5** | 1 | 1 | 1.5 | 2.75 | 10% | live |
| Commerce Ledger | 1.5 | **7** | 2 | 2 | 3.1 | 11% | live |
| Works Ledger | 2 | 2.5 | **8** | 2 | 3.6 | 13% | live |
| Discovery Ledger | 1 | 1.5 | 1 | **6.5** | 2.5 | 9% | live |
| Charter steps | 4 | 4 | 4 | 4 | 4 | 14% | live |
| Dominion | 2.5 | 1.5 | 1.5 | 2.5 | 2 | 7% | end |
| Petitions | 4 | 4 | 4 | 4 | 4 | 14% | live |
| Loyal Estates | 1 | 1 | 1.5 | 1 | 1.1 | 4% | end |
| Awards | 5 | 5 | 5 | 5 | 5 | 18% | end |
| Dossiers/Intel | 0.5 | 0.5 | 0.5 | 0.5 | 0.5 (+2.5 subvert) | 2% | live |
| Debts | −1 | 0 | 0 | 0 | −0.25 | – | end |
| **Total** | **27.5** | **27** | **28.5** | **27.5** | ≈27.6 | | |

Plan identity (own Ledger + Charter) is about 40% of a nation's VP, up from about 8%. No single source exceeds 18%. Every surviving source
averages at least 0.5 VP per nation, and every plan's largest source is its own Ledger.

### 3.7 Race targets (for `tools/batch.gd`, which already logs lead changes and the winner-to-last gap)

- Plan win rate between 0.85× and 1.15× of fair share; subvert overlay between 0.9× and 1.1×.
- Winner–second margin ≤ 4 VP in ≥ 50% of games. Lead changes after round 6: 2–4 per game.
- At round 12, the eventual winner is leading in ≤ 55% of games.

### 3.8 CPU implications (`ai/cpu.gd`, `ai/brain.gd`)

- **Diet**: score each petition's feasibility with the `petition_met` predicate applied to projected state. Champion
  max(feasibility × VP + favour value); give a heavy weight to saving an estate at Favour 1. Champion both when Renown ≥ 6.
- **Pursue active petitions**: add the petition target to `weights()` (for example, a deliver petition reserves the good and blocks its
  export).
- **Charter**: tilt toward the next Charter threshold when within 2 points.
- **Awards**: add a weight for an award when the CPU is within 2 of the leader.
- **Issues**: Resolve when the cost is < 25% of stock; otherwise hold if the Bite is soft.
- **Laws**: prefer a supporter estate aligned with the plan and an opponent that already has Favour ≥ 4.
- **Minister**: appoint the estate whose power matches the plan's FOCUS_W top weights.

## 4. Interfaces

- **Economy**
  - Deliver petitions and Bread Riots consume about 8–12 goods per nation per game: a goods sink (it helps the spoilage problem).
  - Free Trade/Protection touch prices.
  - The Commerce Ledger reads routes, imports and concessions.
  - **Card flow drops** from 7.75 to about 5–6 estate cards per nation. The cards domain should confirm the deck still gains enough cards or
    add another acquisition channel. ⚠ touches VP.
- **Military**
  - Conquest Ledger: route it through `rules.vp` (see bug above). Keep held conquests rival-only and capped by seats.
  - Peace needs an "honours" term worth +2 VP (Dictated Peace) and the Liberation hook.
  - Army Minister morale; the Mutiny and Mobilization rework; war measures change Favour in whole numbers (−1 or −2).
  - War Bonds produce Debt Due, now −2 VP if unpaid. ⚠ touches VP.
- **Growth/map**: Discovery points from voyages and overseas regions; Dominion unchanged; Nobility/Crown agendas read land and unrest.
- **Arcane/intrigue**
  - Discovery points from circles and landmarks; Landmark VP moves into the Discovery Ledger.
  - Magic issues should use the Resolve/Bite format.
  - The Dossiers rule (double vs leader) and the Chancery Minister.
  - Catching a spy must be a stat/event. ⚠ touches VP.
- **Nations**
  - Every nation needs a **pillar estate** (starts at Favour 4); suggested pillar = the first estate listed in `NATIONS.estates`.
  - Perks referencing tiers must be remapped: `scholars` → Academy counts as Minister for the draw only; Chancery-desk nations get
    +1 Ministry seat for Chancery only.
  - Asymmetry lever: the estate mix now decides which petitions a nation sees (Vellaine's Nobility/Crown/Clergy realm plays differently
    from Columbra's Industrialists/Workers).

## 5. Offsets

| Mechanic | Non-pursuer competes by… | Defends by… |
|---|---|---|
| Conquest Ledger | Charter on its own Ledger is worth as much | forts and garrisons; Liberation +1 for retaking; Long Peace / Grand Army awards |
| Commerce Ledger | the same | blockade or war on trade partners cuts routes |
| Works Ledger | the same | wonder race (losers get 60% back); covert theft of enhancements |
| Discovery Ledger | the same | contest landmarks first |
| Awards | each family has two alternatives; Society awards suit any plan | race the leader on its family award |
| Estates/petitions | petitions are cheap whichever estates you have; snubbing is a legitimate cost | Champion-both with Renown; Ministers |
| Laws | optional; 0 Laws = no drift | a Law's opponent can be appointed to cancel it out |
| Issues | Resolve, or hold if the Bite is soft | Clergy Minister, Concordat |
| Dossiers | Chancery Minister, counter-intel | leaders should guard; double VP makes the leader the target |

## 6. Risks and open questions

1. **The Charter could make plans too rigid** (medium risk). Mitigation: thresholds are low (3/6/9), and a hybrid variant could let a
   nation split its Charter over two Ledgers at 4/8.
2. **War is overperforming** (1.2–1.5×). The Conquest Ledger cap (6 + 2 peaces) and Liberation should bound it, but the military fixes to
   defender win rate matter more than VP. Watch whether the war win rate drops below 1.15×.
3. **Five Diets might be too few** to move estates. If Favour barely moves, go to every 2 rounds with a single audience.
4. **Public awards** remove bluff. The private-award variant is an option if playtesters miss it.
5. **Card flow** from estates drops by about 30%. This needs a cards-domain check.
6. **Loyal Estates** +1 per estate at Favour ≥5 might push turtle-pleasing play. It is capped at 5, so watch the average.
7. Discovery numbers depend on how often voyages and expeditions happen after the growth/arcane redesigns. Re-tune the milestones (4/8/12/16/20)
   once those land.
8. The batch JSON lacks per-plan VP by source. Add `vp_<src>_<focus>` stats so the budget table above can be verified directly.

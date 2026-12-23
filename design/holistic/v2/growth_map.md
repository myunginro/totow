# Growth, map and exploration: v2 (simultaneous turns, no timing)

Owner: growth, map and exploration. Confidence: **[H]** high, **[M]** medium, **[L]** low.
Builds on MERGED_v1 (Settle, Sail, Survey/Delve, overseas rules) and simultaneous.md. Sway, loyalty and city-state contests belong to the diplomacy/influence designer; this file covers only how neutral land works as a frontier.

## 1. What simultaneity breaks or changes

1. **Settle races** need a contest rule. simultaneous.md's Works bid has four problems:
   - An overbid is lost: unspent Works convert to only 1/3 Gold.
   - Builders, who have the most Works, win every frontier. The explorer loses the race it is meant to win.
   - In a blind auction you bid high on every target that matters, which is dominant and wasteful.
   - On a tie nobody gets the region and both get a Grievance, so a planning accident creates a casus belli.
2. **Voyage landings** redirect partly at random, with a 50% loss in unsafe seas. Both need fixed rules.
3. **Two Surveys of one site** can compete for a unique find.
4. **Escort** reads army positions, but armies move after claims. It must read the snapshot.
5. **Two nations may attack the same neutral garrison** without being at war with each other.
6. **Pirates move after plans lock.** Unless their move is shown in advance, Patrol is a guess.
7. **The opening.** Blind claims can make a capital's backyard a coin flip. Worldgen must guarantee a safe home ring.
8. **Builds** only target land you hold at the snapshot. Nothing breaks.

## 2. Proposal

### 2.1 Claims: split the land, then compare strength **[H]**
All land-taking resolves together in **resolve step 2 (Claims)**: Settle, Land Grant and voyage landings. Surveys resolve in the same step.

**Ask.** A Settle asks for 2 territories of a wild region (3 for Zaporova). A voyage landing asks for the whole region.

**Claim strength** is read from the snapshot, except for one hidden card:
| Source | Strength | Visible? |
|---|---|---|
| Your land is adjacent | +1 | yes |
| Your Chart on the region (from a Survey) | +1 | yes |
| Your army stood there at round start (Escort) | +1 | yes |
| Land Grant card | +1 | no, revealed with the plan |

**Contest rule.** A region has T free territories.
- If the asks add up to T or less, everyone gets what they asked for.
- Otherwise each claimant first gets floor(T ÷ claimants), up to its ask. Leftover territories then go one at a time to the highest strength. Ties go to the nation lower in projected VP.
- You pay only for the territories you receive. If a Settle gets less than it asked, you gain a **Settlers token** (worth 2 Works toward a later Settle; hold at most 2, 3 for Zaporova) and the card returns to hand with Retain.

**What this replaces.** It replaces the Works bid, Disputed regions and the tie Grievance. No claim is ever wasted completely; the worst case is a smaller share. A shared region is real (territories exist today): a minority holding works at **level 0** and can't be raised in tier until it holds a majority (see 2.4).

**The reveal.** Arrows run from each nation to its target. A contested region flashes and shows one line, for example: "Grain Vale split 2–1. Albis +1 adjacent."

**Settle cost.** Unchanged: 2 + 0.3 × land, halved under territories, plus the flat terrain surcharge (+0 / +1 / +2). Settlers tokens and Homestead tokens become one pool, shown as pips on Grain. **[M]**

### 2.2 Sail **[H]**
- **Launching** is a Home-step order. It spends only your own resources. Costs stay at 3 + 0.5 per leg in Gold, 3 Works and 1 Grain.
- **Public intent.** In-flight voyages show the coast they are heading for and their arrival round, but not the exact region. Rivals can race for the coast without sniping the exact target.
- **Landing.** It happens in the Claims step of the arrival round under the 2.1 rule. Base strength is 0, +1 with your Chart, +1 for the explore plan.
  - The voyage also takes one free neighbour, if nobody else claims it.
  - If it gets nothing, it lands on the best free region on the same coast. A preview shows that pick. If the whole coast is taken, the Gold is refunded and the card returns to hand.
- **No random loss.** A voyage whose route crosses a pirate fleet of 3+ or an enemy Blockade arrives one round later. A Frigate escort cancels the delay.
- **Overseas** rules are unchanged from v1. Colonies produce in full and cost 1 Gold per cluster. Only a Blockade cuts them off. Unpaid upkeep makes them Restless. A cluster of 3+ regions gets a colonial Militia.
- **Landfall** (the first landing on a coast) gives +1 Renown and a free Near find. If several nations land on the same coast in the same round, they all get Landfall. It no longer pays VP directly; see Coast Primacy (2.5).

### 2.3 Survey and Delve (targeting and contest only; the finds belong to arcane) **[M]**
- **Survey** (Reach face, 1 Energy, 2 Gold) targets an unowned region or marker within 2 of your land, **or within 1 of your Survey Sloop or army**. This gives sloops a peacetime job. It resolves in the Claims step.
  - It places your **Chart** on the region (−1 Works and +1 claim strength for you, permanently).
  - It reveals the region's marker.
  - It offers 1 of 2 finds as a dispatch at the next Plan.
- **A shared site.** Every surveyor gets its Chart and its own pick. A unique item (a relic, a hidden circle) goes to the highest claim strength, ties to the lower projected VP. Everyone else draws a replacement Near find.
- **Delve** happens only at the Hole, so only one nation can do it. It is a Home-step order. No change.
- `colony_encounter` is cut. A "Colony Lead" find names a far region: your Chart goes there, and a voyage to it costs 2 Gold less.

### 2.4 Region tiers **[M]**
Tiers stay at 1–3, with the costs economy sets: tier 2 at 4 Works + 1 Grain, tier 3 at 7 Works + 2 Materiel and access to all three goods. The territory-share formula (25% + 75% × share) is replaced by three readable thresholds:
| Holding | Works at | Tier cap |
|---|---|---|
| Minority (less than half the territories) | level 0 | 0 |
| Majority | its tier | 2 |
| Whole region | its tier, +1 Harvest | 3 |

- **Merging peacefully.** A minority holding automatically **Leans** toward the majority holder. The loyalty ladder can then flip it without war. A split frontier becomes a slow squeeze, not a deadlock, and needs no buy-out rule.
- **Terrain caps** stay: marsh is tier 1 until the Drainage Act.
- **Order of steps.** Builds resolve in the Home step, before battles. A region conquered this round keeps any tier just built there.

### 2.5 Explore plan fix: hold the far coasts **[M]**
Diagnosis: explore holds the most land (14.7 regions at round 12) but turns it into few VP. It leaks about 90 goods a game at sea, its colonies are cut off for 20–29 region-rounds, it is war's favourite victim (1.98 wars a game), and its one race (Landfall) pays once. Fixes:
1. **Coast Primacy.** This replaces Landfall's VP in the Discovery Ledger. At game end, the nation with the most regions on each named coast (at least 2) scores **+2 Discovery**; ties go to the lower projected VP. Primacy is held until the end, so it can be contested: navies, landings and Sway can all take it. War gets a target, and the explorer gets something to defend.
2. **Charts give priority.** Surveying now wins frontier races (2.1), not just a discount, and the snapshot shows it.
3. **Explore plan perk:** 2 voyages in flight, plus +1 claim strength on far-shore land.
4. **Overseas logistics** stay as in v1: no leg loss and 1 Gold per cluster. On its own this returns about 90 goods per table, mostly to explorers.
5. **A safe home ring** (2.7) so the explorer isn't strangled at home while its Works go overseas.

Expected explorer gain: about +1.5 VP from Primacy over Landfall, about +1 from goods no longer lost, and fewer early losses. That moves it from about 0.75× to 0.95–1.05×. **[L on the size of the gain]**

### 2.6 Neutral land, great powers, pirates
- **Neutral co-attack** **[M]**. Nations attacking the same neutral garrison in the same round do not fight each other. Each fights the garrison. If the garrison falls, the region goes to the side with the most surviving strength there (ties to the lower projected VP). The other attackers fall back to the regions they came from.
- **The great powers decline** (round_flow §3.6, made concrete) **[M]**. In rounds 10, 12 and 14, the great powers together **shed** ceil(seats ÷ 2) provinces, starting with those farthest from their capitals. They become wild land with a Ruin marker: Survey there is free, and coastal ones can be voyage targets.
  - The shedding is announced on the map **one round ahead**, so the land race is planned in the open.
  - From round 10, the rest of a great power can be attacked under the neutral-kingdom rules.
  - In total, 1.5 regions per seat of late, war-free land, which suits builders and explorers.
- **Pirates** **[H]**:
  - **Intent arrows.** Pirates move after plans are locked, by a published rule: toward the adjacent sea with the most route Gold. The snapshot shows each fleet's next move, so Patrol is a read, not a guess.
  - **Havens.** One per two seats. A haven is taken by landing against 3 Line. Everyone who takes part gets the reward, and the haven's island becomes wild land.
  - **No random loss.** A pirate fleet delays voyages (2.2); it never sinks them at random.

### 2.7 World generation per seat count **[M]**
| Target | 4 seats | 6 seats | 8 seats |
|---|---|---|---|
| Regions (about 26 per seat) | 105–110 | 155 | 205–210 (today 190) |
| Wild home regions per seat | 13 | 13 | 13 (today 11.5) |
| Far coasts (1 per seat, 4–6 regions each) | 4 | 6 | 8 |
| Far regions per seat | 6 | 6 | 6 (today 4.4; raise `far_frac`) |
| Great powers × regions | 2 × 7 | 3 × 7 | 3 × 8 |
| Pirate havens | 2 | 3 | 4 |
| City-state and kingdom within 3 of each capital | 1 + 1 | 1 + 1 | 1 + 1 |

- **Home ring (new).** Every capital has at least 4 wild regions within 2 steps that are 2+ steps closer to it than to any rival capital. In practice no rival can reach them in rounds 1–3.
- **Fair races.** Each coast's nearest launch point is 3–5 legs from at least two capitals. Landfall should arrive in rounds 3–6.
- Wild home land should run out around round 8. The great-power sheds then refill the frontier in rounds 10–15.

## 3. Interfaces
| Domain | What passes between us |
|---|---|
| Round flow | 2.1 replaces the Works bid and the Disputed rule. Landings move into resolve step 2; voyage launch is a Home step; the Seas beat only advances voyages and pirates |
| Scoring | Coast Primacy (+2 per coast) replaces Landfall in the Discovery Ledger, about +2–3 VP per table net. Land from great-power sheds counts for Dominion, about +0.5 per nation (count it at half if the budget is tight). The tie rule "lower projected VP" applies throughout |
| Economy | Settle is paid in this turn's Works. One pool of Settlers tokens. Minority holdings work at level 0. 1 Gold per overseas cluster. New land counts double for admin |
| Military | Escort reads the snapshot. The neutral co-attack rule. Survey Sloops extend Survey range. Pirate intent arrows. Blockade delays voyages. Colonial Militia |
| Diplomacy and loyalty | Minority holdings Lean toward the majority holder. Shed provinces carry no Lean |
| Arcane | Find tables. Unique finds are contested (2.3). Ruin markers on shed provinces |
| Cards | **Land Grant**: half Works, +1 strength, the land starts Restless (upgraded: starts Loyal). Expedition Grant, Hydrographic Survey, Old Map and Cooperatives are unchanged |
| Nations | Zaporova asks for 3 territories and holds 3 tokens. Tavaru: 2 voyages, +1 strength on landings, Landfall +1 Discovery. Tarkhan surveys from an army at range 2. Qolla pays no terrain surcharge |

## 4. Offsets
- **Settle race:** you pay only for what you win. A nation that never contests still gets its home ring, then grows by Sway, the great-power sheds or conquest.
- **Explore and Primacy:** a non-explorer takes coasts with landings or navies (Blockade cuts the colony off, which makes it Restless). Charts are public, so a rival can see which races the explorer will win and go elsewhere.
- **Against an all-in explorer:** Primacy is end-held, so a late landing, a Sway on coastal regions, or a Blockade-then-flip can take it. Its colonies are worth attacking, and its home is thin.
- **Great-power sheds:** you can ignore them, at the cost of about one Dominion step. Every plan has a way in: Settle, voyage or army.
- **Pirates:** Patrol or route around them. A non-trader is barely touched.

## 5. Cuts
- The Works bid, Disputed regions and the tie Grievance.
- Random voyage loss and random redirect (replaced by a delay and a previewed fallback).
- `colony_encounter` and organic growth (already cut).
- The territory yield formula (replaced by the three thresholds).
- Landfall VP (moved to Primacy).
- Deliberately not added: buy-outs, vassals and the Partition event (the shed replaces it).

## 6. Test targets (4 / 6 / 8 seats)
| Stat | Target |
|---|---|
| Explore plan win rate vs fair share | 0.90–1.10× |
| Explore–war war pairs per game | ≤ 1.4 (now 1.98) |
| Claims contested (2+ claimants) | 10–25% of claims |
| Growth orders that fail completely | under 5% |
| Settlers tokens from short claims | 1–3 per nation per game |
| Land per nation at rounds 4 / 8 / 12 | 7 / 10.5 / 13 (explore at most +25% over build) |
| Free wild home land at round 9 | under 10% |
| First Landfall per coast | rounds 3–6; every coast landed by round 10 |
| Coasts with a Primacy holder at the end | 70–100% |
| Overseas cut-off region-rounds | under 8 (now 20–29) |
| Shed provinces taken within 2 rounds | over 75% |
| Voyages delayed by pirates or Blockade | 10–25% |
| Contested unique finds | under 0.5 per game |
| Minority holdings flipped by Lean | 0.5–2 per game |

## 7. Risks and open questions
1. **Shared regions may clutter the map** **[M]**. If so, strengthen the minority holding's Lean, or give the majority holder +1 strength on the rest.
2. **Primacy may overshoot.** If explore goes above 1.10×, cut it to +1 or require 3 regions.
3. **Shedding is a scripted beat.** Alternative: a province goes vacant when its garrison reaches 0.
4. **Land Grant's hidden +1** is the only blind lever. Watch how many races it decides.
5. **CPU.** Brain reads rival reach from the snapshot (adjacency, Charts, armies, voyage coasts) and values a target at T ÷ (1 + expected rivals) territories. Paying only for what you win makes greedy claiming safe. Check that it still Builds.
6. **8 seats.** 205+ regions may be hard to read. Fallback: 24 regions per seat.

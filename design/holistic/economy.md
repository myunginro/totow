# Economy — holistic proposal (Economy designer)

Scope: resources, goods ledger, warehouse, market and exports, prices, trade routes, concessions, region development and enhancements, wonders, admin, region-card economic modes.

---

## 1. Current state

**Resources.** There are 7 currencies: Gold (capped at 25), Works (per turn and not stored, from `passive_works` plus Order plays; any left over becomes Gold at 3:1 in `end_turn`), Energy (3, rising to 4), and 4 goods (Grain, Steel, Fuel, Luxuries). On top of the goods sits a second layer of 4 *categories* (Provisions, Materiel, Fuel, Luxuries; `CATEGORY`, `rules.categories`). Categories gate tier 3, City and Wonder efficiency, and they score Imports VP.

**Ledger** (`economy.economy_round`). Income comes from owned regions: tier-based output, river bonuses, enhancement `output` and `lux`, plus the partner region's good for each route. Demand is a priority-sorted list (front, people, regions/enhancements, colonies). Each enhancement whose input good goes unmet turns *dormant* for the round. Shortages cause Bread Riots, unrest and front penalties.

**Warehouse** (`warehouse`, `overflow`). The cap is 4 per good, plus policies, storage enhancements and Ports. Anything above the cap spoils.

**Market** (`market_clear`). Each round the CPU picks standing orders for every seat with `auto_sell`, using `place_exports`. Export capacity is routes plus `export_bonus` from Sell plays. The clearing price is 0.32 × base × sqrt(wanted/offered), so a good sells for only about 1–2 Gold.

**Routes** (`open_route`). A Route play (or the Canal and Hanseatic specialties) *auto-picks* the best target in reach, so the player makes no choice. A route pays ~1–2 Gold a round (`route_income`), gives the partner 0.5 Gold, and imports the partner's good. VP comes from Trade network (1 each at 3/5/7 routes), Imports (1 per new category, cap 3) and the Merchant Princes award (route count). Paths reroute or block around enemies and pirates (`route_factor`).

**Region-card modes** (`legal_plays`): order, sig, sell, route, invest, patronage, plus military, growth and intrigue modes. *Sig* comes from the `SIG` table: a free effect by region type (gold 2–3 + level, a free unit, draw, renown, sell, route…). *Order* gives level+1 Works, and building is only allowed at regions you Ordered *this turn* (`build_options`).

**Development.** Tier 2 costs 4 Works. Tier 3 costs 8 Works, a "want" good and 3 categories. City costs 8 Works and 2 Lux. Fort, Port and Rail cost 3 each. Each development opens an enhancement draft (3 offers, rarity 62/32/6). Development VP uses milestones on summed tiers (4/7/11/15/20). Enhancements give 1 VP per 3 (cap 4).

**Wonders.** Funded by Patronage (region level × multiplier) or 3 Gold per point; 12–16 points; 2 VP; the losers get 60% back as Gold.

**Concessions.** 3 Gold on an adjacent or routed foreign region gives +1 Gold a round, and 1 VP after 4 rounds if the region is still foreign (cap 3).

**Admin.** Costs 0.25x + 0.01x² Gold, where x is regions beyond 4 (×0.75 with Lux access), plus overseas upkeep.

**Stats (4 seats, per game across the table).** Godot figures first, Python in brackets where they differ:

| Metric | Value |
|---|---|
| Card plays by mode | sig 32, order 23, expand 22, route 7, sell 3, invest 5 |
| Gold earned | export 296 (347), route 287, works→Gold 170 |
| Goods | exported 188–225, **spoiled ~380–405** (Grain 149, Fuel 103, Lux 80, Steel 73) |
| Enhancements | 13 dormant rounds; 26 drafted |
| Shortages | front 41–50, people 5, regions 14 |
| Economy VP | Imports 9, Enhancements 7, Development 4.8, Wonders 4.3–5.2, Trade network 4.6–5.2, Concessions 2.5 (≈ 33 of ~111) |
| Wonders built | 2.1–2.6 |

## 2. Problems (scored against the six criteria)

| Mechanic | Problem | Fails |
|---|---|---|
| Goods value | A good is worth ~1 Gold at market, and more goods spoil than are sold. A stockpile is waste, not an asset. | Interesting, Meaningful |
| Market | Selling is automatic and price changes are invisible, so there is no decision and no interaction between seats. | Interesting, Integrated, Comprehensible |
| Sig play | A free effect with no input (3–5 Gold, a free unit, draw). It beats Order unless you have a build queued. Sell is strictly worse than the Sell-type sigs. | Decision space |
| Build gate | Building needs an Order play *at that region* plus Works, and the payoff is a 1-VP milestone. Tall play earns ~5 VP for the whole table. Build plan sits around 0.75×. | Meaningful, Offsettable |
| Categories | A second taxonomy on top of goods ("Fuel is Fuel and Materiel"). Formula soup. | Comprehensible |
| Dormant enhancements | A silent passive failure: players never see the cost. | Comprehensible, Integrated |
| Routes | Auto-targeted, so there is no choice. The partner barely cares (0.5 Gold) and cannot refuse. VP sits on fixed thresholds that don't scale with seats. At 4 seats the neutral partners are plentiful and safe, so trade overperforms. At 8 seats wars and wealth-scaled pirates choke it. | Decision, Offsettable, scaling |
| Imports VP | A set collection capped at 3 that everyone finishes almost by default (9 VP for the table). A flat bonus. | Meaningful |
| Concessions | VP for a region staying *foreign* is odd; the owner gets nothing and can do nothing. | Offsettable, Integrated |
| Wonders | A Gold sink in a parallel race; the loser refund blunts the stakes. | Integrated (weak) |
| Admin | Tiny, and wide empires barely feel it. Lux reduces it only as an invisible multiplier. | Offset for wide play is weak |

## 3. Proposal

Design thesis: **goods have four exits that compete — consume, build, sell, hold — and each card play decides which exit a region feeds.**

### 3.1 Resources: 3 goods instead of 4, and no categories (confidence: medium-high)

- **Grain** feeds people, drives organic growth, and covers garrison and army rations.
- **Materiel** (Iron & Coal; Steel and Fuel merged) covers building, mustering, the modern units' front upkeep, rails, forts and steam ships.
- **Luxuries** cover courts, Cities, estates, enhancement activation, wonders and admin relief.
- Gold (cap 25), Works (per turn) and Energy stay as they are.
- **Delete `CATEGORY`.** "Access to a good" means producing it or importing it by route. Tier 3 needs access to all three goods.
- Region goods: Steel and Fuel regions (Arsenal, Ironworks, Railway Hub, Coal Valley, Oil Seep, Wild Moor) all yield Materiel. Oil Seep becomes "Materiel; ×2 output at tier 3" (its late-game identity).

*Fallback if the military designer needs a separate Fuel logistics lever:* keep Fuel as a 4th good used only by rails, steam ships and wonders, but still delete categories.

### 3.2 Warehouse and spoilage

- One **shared national warehouse**: 12 + 2 per Port + storage enhancements and policies, spread across all goods. The player chooses what to hold.
- Overflow is no longer destroyed. It is **dumped**: sold at half the current price, and it counts as supply for the next price update. Waste becomes a cheap sale that also depresses the price for everyone.
- Grain held above 6 at round end spoils 1 (food doesn't keep), which keeps grain hoarding honest.
- Target: spoil plus dump under 60 goods per game (now ~400).

### 3.3 Market: visible prices, sell *and* buy (confidence: high)

**Price track.** Each good has a public price that moves within a range:

| Good | Base | Range |
|---|---|---|
| Grain | 2 | 1–5 |
| Materiel | 3 | 1–7 |
| Luxuries | 4 | 2–9 |

**Price update** at round end: P ← P + (table shortages + units bought − units sold − units dumped) / seats. Round to 0.5, then drift 0.5 toward base.

**Market depth = seats.** At 4 seats one trader moves the price twice as fast as at 8, so a trader floods and saturates their own market sooner. Trade becomes self-limiting at low seat counts and scales up at high ones.

**Standing orders** (end of round, simultaneous, all at the displayed price):
- *Sell* up to your Export capacity.
- *Buy* up to the same capacity at P + 1.
- Export capacity = 1 per working route + 1 per Port, capped at 6.

**Buying** is the key new valve. Gold turns back into goods, so a war nation can buy Materiel and a builder can buy Lux. Holding goods becomes speculation: hoard Materiel when wars are brewing, because shortages spike its price.

**UI.** A price strip with arrows on the HUD. The "auto-sell surplus" toggle stays, but it now shows the projected Gold.

### 3.4 Region cards: three economic faces (confidence: high on structure, medium on numbers)

Each region card offers **Work**, **Harvest** *or* **Specialty** (a region has one or the other), and **Trade**, plus the other domains' modes (muster, expand, voyage, covert, envoy). The old order, sig, sell, route, invest and patronage modes collapse into these.

1. **Work**: +(level+1) Works.
   - **Works become a national pool.** You can build at *any* owned region; Working that region itself gives a 1-Works discount there. This removes the double gate that hurts builders.
   - A Work play may instead pour its Works into a Wonder (this replaces Patronage; see 3.7).
2. **Harvest** (any region with a good): gain (level+1) of the region's good now.
   - This competes with Work directly: goods now or Works now.
   - It is right when prices are high, a shortage looms or a wonder needs goods. It is wrong when the warehouse is full.
3. **Specialty** (regions without a good, and a few rare goods regions): the `SIG` table is rewritten so most specialties are **converters** that consume stock, not free income. See the table below.
4. **Trade** (sub-choice):
   - **Open route** — the *player* picks the partner.
   - **Ship** — sell up to (level+2) goods now at the current price, outside your export capacity.
   - **Invest** — create a concession.
   - Open route needs a Port, Mercantile or Maritime tag, the capital, or a land partner within reach. Ship and Invest work from any region.

**New `SIG` table** (only regions that lose free income change; other domains own unit and renown specialties):

| Region | Old | New Specialty |
|---|---|---|
| Market Town | +3 Gold + level | **Fair**: Ship up to 4 goods at price +1 |
| Old Mint (Lux) | +3 Gold + level | **Coinage**: 2 Lux → 7 Gold |
| Residenz, Naval Base, Oil Seep, Rubber Forest | +2 Gold + level | Residenz: **Court**: 1 Lux → calm 2 + 1 renown. Naval Base: free sea route redirect + repair. Rubber Forest: **Plantation**: Harvest 2 Materiel, and its good counts as a route import for the owner. Oil Seep: Harvest |
| Breadbasket, Coal Valley, Spice Coast, Tea Hills (sell 1–2) | export bonus | Harvest (+1 at tier 3) |
| Vineyard Hills | gold_rel | **Grand Cru**: Ship 2 Lux at price +2, and +1 relation with the buyer polity |
| Canal Junction, Hanseatic Harbor | auto route | **Entrepôt**: open a route *and* raise export capacity by +1 this round |
| Arsenal, Ironworks, Fortress, Garrison, Forest March, Horse Plains, Mountain Pass | free unit | → military domain: suggest "muster here at −2 Works and −1 Materiel" instead of a free unit |
| Poor Farm | +2 + level Works | Harvest Grain, or Work +1 |

Expected play mix (per nation-game): Work ~7, Harvest/Specialty ~7, Trade ~4, other domains ~8. Today it is sig 8, order 6.

### 3.5 Development: tall play pays (confidence: medium)

**Build costs** (from the national Works pool):

| Build | Works | Goods |
|---|---|---|
| Tier 2 | 4 | 1 Grain |
| Tier 3 | 7 | 2 Materiel, access to all 3 goods |
| City | 8 | 2 Lux + 2 Materiel |
| Fort | 3 | 1 Materiel |
| Rail | 3 | 1 Materiel |
| Port | 3 | — |

**Output stays** as now (goods regions 1/1/2 and +1 for a City; Grain = level). It is worth far more now that goods trade at 2–5 Gold.

**Development VP** replaces the milestones: at game end, 1 VP per tier-3 region and +1 per City (cap 10). This overlaps Grand Towns: recommend the scoring designer cut Grand Towns or make it Cities-only.

**Admin rewards tallness.** Admin = 0.5 Gold per region beyond 6. Each City −1. A region conquered or settled within the last 4 rounds counts double. Each Lux paid covers 2 Gold of admin (this replaces the invisible ×0.75). Wide war and explore empires feel a real Lux and Gold drain; tall builders barely pay.

### 3.6 Enhancements: an activation cost replaces dormancy (confidence: high)

- **Passive enhancements** (`output`, `lux`, `store`, `route_yield`) always work and consume nothing.
- **Play-triggered enhancements** (works, gold, draw, spies, renown, calm…) require **1 unit of their input good when the card is played**. Example: "Monastery (needs 1 Lux): +1 Gold, purge".
  - The UI shows the cost on the card, Slay-the-Spire style.
  - If you choose not to pay, the card still plays its base face.
- Map the `ENH_INPUT` table onto 3 goods: military, works, cycle and surge → Materiel; draw, gold, renown, spies, intrigue and patronage → Lux; order → Grain.
- This puts a goods choice into every enhanced play and deletes the hidden dormancy pass from `economy_round`.
- Keep the draft and 1 VP per 3 (cap 4).

### 3.7 Wonders: the big goods sink (confidence: medium-high)

- Each wonder has a **material cost**, e.g. Cloud Dreadnought costs 14 Works, 6 Materiel and 3 Lux.
- You fund it in any order via Work plays (as patronage) and by committing goods from stock at any time (a free command).
- Gold can substitute at 3 per point, as now.
- **2 VP → 3 VP**, and wonder effects stay strong.
- **Loser refund drops to 40%**, returned as *goods* in the wonder's material to your stock (subject to the warehouse cap). It is a race with stakes.

Wonders give builders a reason to stockpile, and they put the builder's stockpile at risk of theft (see Interfaces).

### 3.8 Trade identity: partners, embargoes, seat-scaling (confidence: medium)

**Routes are bilateral.**
- A route to a **neutral** polity (kingdom or city-state) pays 1 Gold a round and imports its good.
- A route to a **rival nation** pays **2 Gold to you and 1 Gold to the partner**, imports the good both ways (each side gets 1 of the other's region good), and gives +1 relation a round.
- War cancels routes between the belligerents, so interdependence becomes a real deterrent.

**Embargo** (any nation, free action on your turn, once per round):
- Name a nation. Every route between you breaks, and neither can reopen one for 3 rounds.
- This costs *you* the route income too.
- It is the direct counter to a runaway trader. At 4 seats a lone trader is easy to isolate; at 8 seats embargoes dilute.

**Trade network VP** replaces Trade network, Imports VP and concession VP. At game end, count live partners:
- +1 per neutral polity (max 3);
- +2 per rival nation;
- +1 per concession held 4+ rounds (max 2);
- cap 8.

How it scales with seats:

| Seats | Ceiling | Effect |
|---|---|---|
| 4 | 3 neutrals + 3 rivals ×2 = 9 | Every rival must keep trading with you, and each can embargo |
| 8 | 7 rivals possible | Partners are plentiful, so the cap binds, and disruption is offset by redundancy |

Pirates should scale with **per-seat** lane wealth, not table total (military interface). That removes the 8-seat choke.

**Merchant Princes award** counts partners, not routes.

**Route slots**: 2 + Ports/2 + Merchants tier 2, cap 6. The Charter card +1.

### 3.9 Concessions (Trade → Invest)

- Pay 3 Gold at a foreign region (adjacent or on a route). You gain **1 of its good per round** (new output, not taken from the owner). The owner gets +2 Gold once and +1 relation.
- **Nationalise**: the owner may play that region's card to seize the concession. The owner then gains the output, you lose the stake, there is −3 relation, and the owner takes −1 renown.
- On a city-state region, a concession also gives +1 relation a round toward annexation.

## 4. Interfaces

**Military**
- The Steel+Fuel → Materiel merge rewrites `UNIT_DEFS` garrison and mobil baskets into Grain, Materiel and Gold.
- Free-unit specialties become muster discounts.
- War cancels mutual routes. Front demand draws from the shared warehouse.
- Pirates scale per seat.
- Convoys and blockades are unchanged (`route_factor`); a blockade also zeroes export capacity at that Port.

**Growth/map**
- Organic growth still runs on spare Grain (Grain base price 2 keeps the trade-off honest).
- Voyages cost Gold + Grain. Overseas regions count double for admin while new.
- Rubber Forest and Oil Seep identities change.

**Scoring/society (touches VP totals)**

| Source | Before (4 seats, table) | After (estimate) |
|---|---|---|
| Imports | 9.2 | 0 (cut) |
| Concessions | 2.5 | 0 (folded into Trade network) |
| Trade network | ~5 | ~14 (trader ~7, others ~2) |
| Development | 4.8 | ~10 |
| Wonders | ~4.5 | ~7 |
| **Net** | | **≈ +10 VP**; offset by trimming Awards or Petitions (both flat today) |

- Petitions of the "deliver" type now draw on valued goods. Recommend they pay about price + 1 in VP-equivalent.
- Merchants estate gains from Ship and partner count, not raw sales.
- Grand Towns overlaps the new Development VP.

**Arcane**
- Rites that are economy substitutes (Alchemist's Gold etc.) should become converters too (e.g. "transmute 2 Grain → 2 Materiel").
- The arcane enhancement family keeps its mage cost and needs no goods.

**Intrigue**
- Add a covert **Pilfer**: steal up to 3 goods from a target's warehouse. Big stockpiles invite it; Bonded Warehouses and Fort regions defend.
- This gives covert play a second verb besides stealing Gold.

**Nations**
- Retune the perks:
  - `silver`: Materiel sells at +1;
  - `caravans`: land routes reach +2 and are immune to pirates;
  - `sea_yield`: +1 Gold on sea routes;
  - `neutrality`: +1 Gold per route while at peace;
  - `ind_levelup` and `foundry_supply`: Materiel discounts on builds.
- Bank of Vantaro, Silver Mountain and Admiralty Order (flat 4 Gold) should become converters or partner-scaled effects.
- Maritime and Mercantile nations get route slots, not flat Gold.

**CPU (`cpu.gd`)**
1. **Shadow price** per good: sv(g) = max(market P, value of the next planned use: build queue, wonder target, front need in the next 2 rounds, petitions).
2. Value Work by the best build per Works (reuse the `spend_works` scoring), Harvest as (level+1)·sv minus overflow, and Ship as k·P.
3. Market orders: sell stock above a reserve (2 rounds of demand plus planned use); buy when shortage is forecast and Gold > 8.
4. Partner choice: maximise marginal Trade VP, then route Gold, avoiding likely enemies.
5. Embargo heuristic: embargo X if X is in the VP top 2, X's Trade VP lead ≥ 2, and our income from X < 1.5 a round.
6. Nationalise if the concession output is ≥ the relation value lost.

## 5. Offsets

| Mechanic | Non-pursuer competes by | Defence against it |
|---|---|---|
| Market speculation | Ignore it: auto-sell surplus still earns base value | Dumping your own surplus crashes a hoarder's price |
| Trade network | Development, Wonders or War VP (similar ceilings, ~7–10) | **Embargo**; war cancels routes; navy and pirates block; Nationalise concessions |
| Tall development | Wide play: more regions, Dominion, Conquests | Conquer a City (it keeps its tier); Pilfer the stock |
| Wonders | Skip them; there is a 40% refund if you joined and lost | Out-fund; Pilfer the goods; blockade the material imports |
| Enhancement activation | Play unenhanced faces; cheaper | — (internal choice) |
| Admin | Stay tall, or carry Lux | — (self-limiting) |
| Buying goods | Produce your own | Prices climb on heavy buying, so the buyer pays a premium |

## 6. Risks and open questions

1. **Gold inflation.** Goods at 2–5 Gold could flood the economy with Gold. Mitigations: sig Gold removed, route Gold to neutrals cut to 1, and the 25 cap kept. Check `probe_gold` after the change. Confidence medium.
2. **The Materiel merge** depends on the military roster. If the units want Fuel-specific logistics, use the 4-good fallback. Either way, categories must go.
3. **Embargo and kingmaking.** CPUs ganging up on the trader could over-correct at 4 seats. Start with "only the target and initiator lose routes"; check that trade wins ~1.0× at 4, 6 and 8 seats.
4. **The national Works pool** could make Work plays too flexible. If builders overshoot (>1.15×), restore "build only at a Worked region or the capital".
5. **The simultaneous-price market** can let everyone sell at a high price in the same round. That is acceptable (prices crash next round) and readable. A sequential pro-rata clear is the fallback.
6. **VP totals** rise ~10 per table. The scoring designer must trim Awards or Petitions.
7. **Open: should rivals need *consent* for routes?** Recommendation: no. The free Embargo is a cleaner veto and keeps the AI simple.
8. **Implementation order:**
   1. goods merge and categories removal;
   2. shared warehouse, dumping and visible price, buy and sell;
   3. card faces and the `SIG` rewrite;
   4. enhancement activation;
   5. trade, embargo and partner VP;
   6. development, admin and wonders.

   Rerun 4, 6 and 8-seat batches after steps 3 and 5.

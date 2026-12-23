# Economy v2: simultaneous turns, no timing

Designer: economy. Builds on MERGED_v1 §Economy, review_economy.md and simultaneous.md. Scope: Gold, Grain/Materiel/Luxuries, Works, production, upkeep, market, routes, embargo, concessions, debt, industry, buildings and wonders.

## 1. What simultaneity breaks or changes

1. **Selling at the shown price is a free lunch** when everyone plans on one snapshot. The price must clear on *this* round's orders. Ship and Trade Fair "sell now" escapes, and Speculation's limit order, go.
2. **Buy orders can overspend** if the clearing price rises. Needs a funding rule and a debt valve.
3. **Neutral trade partners become a race**, and v1 had no limit (one reason Trade over-wins at 4 seats). Embargo vs a same-round route needs a rule.
4. **Wonder races can finish in the same round.** "First to complete" means nothing.
5. **Goods bought arrive after you plan**; Works in a lost Settle bid need a fate; Steal, Pillage and upkeep must read stock at a fixed step.

## 2. Proposal

### 2.1 Step order (high)
| Step | Economic content |
|---|---|
| Plan | Start with passive Works (Industry, 2.6). Work, Harvest, build, Commission, set market orders, enhancement costs |
| Resolve 1 Home | Builds, Harvest, Commissions apply. Cannot fail. |
| Resolve 2 Claims | Embargoes, then route berths, then concessions; Settle bids |
| Resolve 3–5 | Spy Steal (takes from stock left after Home), battles, Pillage, Blockade |
| Resolve 6 Market | One clearing per good (2.2). Bought goods arrive now |
| Upkeep: Ledger | Production, route income, Grain upkeep, Gold upkeep, admin, overflow, debt |

Bought Grain arrives before Ledger, so you *can* buy your way out of a famine you foresee. Goods bought this round cannot be built with until next round.

### 2.2 Market: one clearing price per good per round (high)
- Each good has a public integer price: Grain base 2 (1–5), Materiel 3 (1–7), Luxuries 4 (2–9).
- In Plan you enter **quantities only**: buy N or sell N of a good, never both. No price conditions.
- At step 6, the table's **net** = units sold − units bought (all seats, plus last round's dumped Glut).
- **Depth = number of seats.**

| Net this round | Clearing price |
|---|---|
| net sold ≥ 2 × depth | shown − 2 |
| net sold ≥ depth | shown − 1 |
| within ± depth | shown; then it steps 1 toward base for next round |
| net bought ≥ depth | shown + 1 |
| net bought ≥ 2 × depth | shown + 2 |

- Everyone trades at the clearing price. Sellers get P; buyers pay **P + 1** (the spread is the Gold sink).
- The world market fills every order. There is no rationing, so there is no contest except the price.
- **Funding.** You may only queue buys you can pay at shown price + 1. If the price rises, the extra comes from your treasury at Ledger, into debt if needed (2.8).
- **Volume cap** (buy + sell per round) = 2 + 1 per route + 1 per Port, max 8. Ship, Trade Fair and Speculation add volume outside the cap but still trade at the clearing price.
- **Standing orders persist** between rounds. The default is "sell surplus above a reserve of 2 per good", computed from your own stock after Home. Most players set it once.
- **Why it's a real guess:** the price is public, stocks are public, and last round's orders are public after reveal. What the others do this round is hidden. A spike invites everyone to sell, so the crowd erases the spike.
- **Reveal:** one strip per good shows each nation's order as a bar, the net against the depth marks, and the arrow.

### 2.3 Warehouse and overflow (high)
- One shared warehouse: 12 + 2 per Port + Laws and enhancements.
- Overflow at Ledger is dumped at half the clearing price. Those units show as **Glut** on next round's strip and count as sold in next round's net. The snapshot shows the glut, so everyone can plan around it.
- Warehouse contents are public on the dossier.

### 2.4 Region card faces (high on structure)
- **Work:** + (level + 1) Works this turn.
- **Harvest:** + (level + 1) of the region's good now. Specialties are kept only for the ~8 regions without a good (review_economy §3).
- **Trade**, with three options:
  - Open a route (2.5).
  - **Ship**: add (level + 2) to this round's sell order, outside the cap, at the clearing price.
  - **Invest**: a concession (2.7).

Harvest + Ship is the trader's turn; Work + build is the builder's turn.

### 2.5 Routes and berths (medium)
- **Slots:** 2 + 1 per Port (max +2) + at most 2 bonus slots; cap 6.
- **Neutral partners have berths:** city-state 1 (its Patron has 1 more, reserved), neutral kingdom 2, declining great power 3 (from round 10).
- **Opening a route to a neutral is a sealed bid.** Route Claim = Gold offered (min 2) + Influence pips in that polity + 2 if you are its Patron.
  - Free berths go to the highest Claims.
  - Ties for the last berth go to the nation lower in projected VP.
  - Winners pay their offer. Losers are refunded, and the card returns with Retain (simultaneous.md).
  - A held berth stays held until war with that polity or Embargo. Nobody can outbid a holder.
- **Route to a rival nation:** no berth, no consent. The opener gets 2 Gold and 1 of the partner's good per round. The partner gets 1 Gold and 1 of the opener's good, and relations +1 per round.
- **Route to a neutral** pays 1 Gold + 1 good per round.
- **Income at Ledger.** A route pays nothing that round if a Blockade covers its port, or if its path crosses a region held by a nation at war with either end. Each pirate-held sea on the path (positions from the snapshot) is −1 Gold.
- **War cancels routes** between belligerents at the step where war begins.

### 2.6 Production, Industry and admin (medium)
- **Passive Works today scale with land** (`rules.passive_works`: 0.5 × level for every region). That feeds conquest the builder's resource. **Replace it with Industry:**
  - +1 Works per tier-3 region;
  - +1 per City;
  - +1 per Industrial region at tier 2+.
  - Regions taken in the last 3 rounds give none.
- Passive Works are known at the start of Plan, so builders plan a full turn.
- **Admin:** 1 Gold per 2 regions beyond 6 (rounded down), −1 per City. Land taken within 4 rounds counts double.
  - A standing toggle pays admin in Luxuries (1 Lux = 2 Gold).
- **Leftover Works → Gold 3:1** after Claims. This includes Works from lost Settle bids, so a blind bid is never wholly wasted.

### 2.7 Concessions (medium)
- Pay 3 Gold at a foreign region on a route or next to you. You get 1 of its good per round. The owner gets 2 Gold once and +1 relation.
- No limit per region, so there is no contest.
- A concession is frozen (no output) while you are at war with the owner.
- Count 2 for Commerce.

### 2.8 Debt (medium)
- **Overdraft.** If Ledger would take Gold below 0, you take one **Debt Due** per 3 Gold short (rounded up).
- Debt Due stays in hand (it clogs a slot), resolves for 3 Gold, and is −1 VP if held at the end.
- This is the only valve that absorbs price risk without timing. There is no voluntary loan (War Bonds already is one).
- **Gold cap 25** is applied once, at the end of Ledger.

### 2.9 Building and wonders (high on contest, medium on numbers)
- **Build costs** as MERGED_v1:
  - Tier 2: 4 Works + 1 Grain.
  - Tier 3: 7 Works + 2 Materiel, and access to all three goods.
  - City: 8 Works + 2 Luxuries + 2 Materiel.
  - Fort and Rail: 3 Works + 1 Materiel each.
  - Port: 3 Works.
- All builds use this turn's Works and stock at the start of Home. Builds cannot fail.
- **Wonders.** Cost = (old points − 2) Works + 5 of its material + 2 of a second good. Example: Cloud Dreadnought 14 Works, 5 Materiel, 2 Lux.
  - Fund each round by Commission: Works from Work plays, goods from stock, Gold at 3 per Works.
  - Progress is public in the snapshot; this round's funding is hidden.
- **Same-round completion:** the higher total committed wins, and overfunding counts. That is a real bid in the final round. A tie goes to the nation lower in projected VP.
- **Losers** get half of everything committed back. In a dispatch they choose how to take the Works half: progress on another unclaimed wonder, or Gold at 3:1. Goods return to the warehouse.
- **Wonder cap: 2 per nation.** At the cap you cannot Commission. 3 VP each.

### 2.10 Embargo (medium)
- A free order, once per round, resolved first in Claims. It **beats a route between the same pair opened the same round.**
- It breaks every route between you and the target, and neither side may open one for 3 rounds.
- **New:** the target's routes may not path through your land or home seas. They reroute if possible, else break.
  - This gives a trader's neighbours geographic leverage.
- You cannot embargo the same nation again for 6 rounds. Not an act of war.

### 2.11 How Build and Trade win against War
| Lever | Effect |
|---|---|
| Home step cannot be disrupted | A builder's turn always lands; a war turn is a guess against postures |
| Industry replaces land-scaled passive Works | War no longer earns Works for land, and builders compound |
| **Grandeur points bank when built** (T3, City, wonder) | A conqueror takes the region's output, not the builder's points |
| **Commerce banks after a route is held 3 rounds** (review_economy #4) | Late wars deny future points, not past ones |
| Materiel price rises when warlords buy | Builders who stockpiled Materiel early can sell into war |
| Berths (Trade nerf at 4 seats) | Free neutral partners now need a bid and are contested |
| Depth = seats | A lone trader moves the price at 4 seats twice as fast as at 8 |

Expected: Build 0.7–0.8x → 0.9–1.05x; Trade 1.0–1.35x → 0.95–1.1x (confidence: low-medium until simmed).

## 3. Interfaces
- **Round flow:**
  - Market is resolve step 6; Ledger runs in Upkeep after it.
  - Delete the Market entry from Upkeep in simultaneous.md (it appears twice).
  - Leftover Works convert after Claims.
- **Military:**
  - Gold and Materiel upkeep is taken at Ledger.
  - Pillage takes the region's Ledger output; Ravaged gives none.
  - War cancels routes at the step where war begins.
  - Blockade zeroes routes at the port and its Port volume.
  - Mercenaries are paid in Gold at Ledger and can trigger the overdraft.
- **Growth:**
  - I need neutral berths: city-state 1 + Patron 1, kingdom 2, great power 3.
  - Influence pips feed the Route Claim.
  - Same tie-break as land Claims, except a route tie goes to lower VP, not Disputed.
- **Scoring:**
  - Grandeur banks on build; Commerce banks on a 3-round hold.
  - Wonder cap 2; Debt −1.
  - This touches VP: banking raises builders and traders by about 1–2 VP each. Trim the Commerce cap from 8 to 7 if the table goes over 118.
- **Intrigue:** Steal takes 2 goods or 2 Gold from stock after Home. If there is none, it fails and is refunded.
- **Cards:**
  - Ship, Trade Fair and Speculation trade at the clearing price.
  - Speculation becomes: up to 3 (upgraded 5), outside the cap, buy with no spread or sell at +1, Retain. No limit order.
  - Debt Due resolve stays at 3 Gold.
- **Nations:**
  - Novgara: +4 warehouse, and its glut sells at full price.
  - Arms Exporter and Protection: Materiel sells at +1 (the seller's bonus, not a price move).
  - Pashar Caravanserai: rival routes ending there pay it +2.
- **CPU:**
  - Each rival's market order is predicted as its last revealed order.
  - The CPU projects the net against depth, then sells when the expected clearing price ≥ its shadow value.
  - Route bid = Claim of the visible rivals within reach + 1, if the berth is worth ≥ 6 Gold over the game.
  - It funds a wonder's final round with an overbid only if the rival's progress is within one round of done.

## 4. Offsets
| Mechanic | Skipper competes by | Pushback on an all-in player |
|---|---|---|
| Market | Default standing order earns near base | Sell into their hoard's spike; dump to crash it |
| Routes and berths | Commerce is one Ledger; Grandeur, Conquest and Discovery are equal | Bid for berths, Embargo plus path denial, war, Blockade, pirates |
| Building | Works go to musters, Settle bids and voyages | Conquer the region's output; buy up Materiel |
| Wonders | 2 per nation cap; 50% refund | Overbid in the final round; Steal goods |
| Debt | Never needed | — (self-inflicted) |

## 5. Cuts and simplifications
- Limit orders, and sales at the snapshot price (Ship, Trade Fair).
- Shortage pressure in the price formula: prices move only on trades.
- Half-Gold prices: integers only, and at most ±2 per round.
- Route consent and Nationalise.
- Concession contests (unlimited per region).
- Voluntary loans; the overdraft is the only new debt rule.
- Land-scaled passive Works.
- Grain spoilage, and the second "Market" beat in Upkeep.

## 6. Sim test targets
| Stat | Target |
|---|---|
| Plan win rate Build / Trade, 4, 6 and 8 seats | 0.9–1.1x |
| Goods spoiled + dumped per game | < 60 |
| Rounds a price moves (per good) | 30–60% |
| Good-rounds at floor or ceiling | < 15% |
| Route berth bids contested, per game per seat | 0.5–2 |
| Berth ties | < 0.3 per game |
| Wonders built (4 / 8 seats) | 2–3 / 3–5 |
| Same-round wonder completions | < 0.4 per game |
| Debt Due from overdraft per nation-game | 0.2–1 |
| `works_to_gold` per game, 4 seats (now 170) | 60–110 |
| Gold at round 12 per plan | within ±25% of the mean |
| Market orders that are the unchanged default | 40–70% (lower means fiddly, higher means irrelevant) |

## 7. Risks and open questions
1. **Depth = seats may be too shallow** at 4 seats if buying stays rare: prices sit at the floor. Fallback: depth = seats + 2.
2. **Bank-on-build may over-protect builders** from war. Then bank only Cities and wonders.
3. **Berths:** first-round grabs may lock neutrals for the game. Fallback: a berth reopens to bids every Diet.
4. **Path-denial Embargo** needs pathing that already exists (`land_path`, `sea_path`). If it is unreadable, drop it and keep the plain Embargo.
5. **The overdraft could be abused** to buy big then default (−1 VP per 3 Gold). Watch for it. Fallback: buys capped at Gold ÷ (shown price + 1).
6. **Open:** should rival-nation routes give the partner Commerce too? Not proposed, which keeps Commerce tied to the opener's slots.

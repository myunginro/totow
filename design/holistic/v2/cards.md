# Card engine v2: decks, hand, Energy and all 42 cards under simultaneous play

Designer: card engine. Inputs: `../cards.md`, `../review_cards.md`, `../simultaneous.md`. Binding: simultaneous turns, no timing mechanics, no Reaction cards.

Step codes used below: **D** Desk, **1** Home, **2** Claims, **3** Influence, **4** Movement, **5** Battles, **6** Market, **U** Upkeep. Steps 1–6 are `simultaneous.md`'s. Desk is new (§2.3).

## 1. What simultaneity breaks or changes here

1. **Reaction is gone.** Change of Orders and Black Chamber were the only cards for the defending side. They need planned replacements, or defence has no cards at all.
2. **The v1 patches go too.** Armed slots, Standing cards and Now/Order tags were all timing workarounds. All three are cut.
3. **Every card is an order.** Each card needs a fixed resolve step. Cards whose text says "next", "until your next turn", "else" or "when X happens" have to be rewritten.
4. **Draw cards.** If "draw 2" resolved at step 1, the cards would arrive after Plan had closed. Draws need their own step.
5. **Failure is new.** A card can now lose a contest it could not see coming. Without a refund rule, contested cards are strictly worse than safe ones.
6. **Retain matters more.** You can't respond mid-round, so holding a card is the only way to be ready for a round you expect. That's a feature.
7. **Information.** Rivals plan from the snapshot. What the snapshot shows about your deck is now a design lever: the card list is public, the hand is hidden.
8. **Dispatches.** Offers (finds, measures, City upgrades) can't interrupt the resolve. They arrive at the next Plan and use its timer.

## 2. Proposal

### 2.1 Decks and refill (confidence: high)
- **Two decks, one hand.**
  - The **Land deck** holds your region cards.
  - The **Court deck** holds Decrees, Measures, the Signature, Rites and Issues.
- **Refill at the start of Plan:** draw up to **3 Land + 2 Court**. Land rises to 4 from 12 regions.
  - A Retained card counts toward its own deck's number.
  - An Issue takes no slot: draw a replacement.
  - Each deck uses its own per-player RNG stream.
- **Retain cards stay automatically.** During Plan you may discard any of them for free, to get a fresh draw next round. The capital card has Retain and a **Govern** face (1 Energy: enact or repeal a Law). Cities have Govern too.
- **End of round, at Upkeep:**
  - Discard everything that isn't Retained.
  - An unresolved Issue Bites, then goes to the discard pile.
  - Debt Due, Fey Debt and Nationalist Surge stay in hand.
- **Starting Court deck (4 cards):** Signature, Administration ×2, Muster the Reserves.
- **Public and hidden:**
  - **Public:** both deck sizes, your full Court card list, upgrades, the Reliquary, and the *number* of Retained cards.
  - **Hidden:** which cards are in your hand.
  - **A Dossier reveals the hand.**

  This is the planning information. "She owns Staff College and is holding 2 cards" is a real read and a real bluff.

### 2.2 Energy (confidence: medium-high)
- 3 Energy.
- A 4th from your first Minister, appointable from the **round-6 Diet**. Early Minister (2 Renown) lowers the bar to Support 4 but not the date.
- **Everyone has 4 from round 10.**
- The cap is 4. Folded Hour and the Iron Crown can make it 5 once.
- **Spending:**
  - A region card costs 1, +1 if the region is Restless or worse.
  - Decrees cost 0–2.
  - Army orders that carry no card (Invest a siege, Pillage, Storm) also draw on Energy. That gives Plan its main tension: cards against army orders.
- There are only **5 zero-cost cards**, and each pays a printed price: Overtime, War Bonds, and three Exhaust finds.

### 2.3 Resolve steps for cards (confidence: high)
| Step | What cards do here | Can it collide? |
|---|---|---|
| **D Desk** (inside Plan) | Draw, prepare, +Energy. Resolves the moment it's played, from your own RNG stream. **It can't be taken back.** | No. Private and deterministic |
| 1 Home | Works, Calm, musters, builds, Laws, issue resolution, Security, Counter-intelligence, upgrades, voyage launches | No. Your realm only |
| 2 Claims | Settle and Land Grant, Survey | Yes. Claim contest |
| 3 Influence | Sway and Envoys; spy operations; **every hostile act on a rival's or neutral thing** (rites included) | Sums per target; ops roll against Security already set in step 1 |
| 4 Movement | Forced March, new ships' moves | Yes. Meetings, swaps |
| 5 Battles | Edge and pairing modifiers | Yes. Battle |
| 6 Market | Sales and buys at the **snapshot price**; the net moves next round's price | Aggregate only |
| U Upkeep | Bites, Levée Militia, landings at Seas, weariness | Landing contest (Seas) |

**The card-text test.** A card may say "if X" only when one of these holds:
- (a) X is known when you press Ready, from the snapshot or your own plan.
- (b) X changes what you *gain*, never what you *do*. Example: "+1 Renown if it wins".

No card branches on rivals' plans. Every card that reads a rival or a price reads the round-start snapshot.

**Failed orders.** If a contest makes a card impossible (the land was claimed, the army died):
- Gold and goods are refunded.
- Committed Works become leftover Works, which convert to Gold at 3:1 at the Ledger.
- The card **returns to your hand next round with Retain once** and counts toward its deck's refill.
- The Energy is spent.

This makes a contested card cost tempo, not the card.

### 2.4 Offers, dispatches, thinning, upgrades (confidence: high on the rules, medium on the numbers)
- **One offer rule:** every offer is face up. Take one card, or **Retire** one Court card instead.
  - A taken card goes to the discard pile, so it is never played in the round you took it.
  - Retire is capped at one per Diet span.
  - The Court deck can't go below 5 cards.
  - The Signature and Issues can't be Retired.
- **Sources:**
  - Diet Gift: the champion estate's 2 Commons + its Rare, or "Upgrade 1" while the Rare is locked below Support 5. About 5 per game. Picked in the Diet phase (90 s).
  - War Measures: the first time weariness reaches 3, 6 and 9, one card per lane.
  - Finds: from Survey and Delve.
  - Rites: one per allied circle.
  - Issues.
  - Relics go to the face-up **Reliquary**, not the hand. Invoking one costs 0 Energy.
- **Dispatches** sit in a tray at the top of Plan and share its timer.
  - A dispatch still open when you press Ready (or the timer ends) is answered by Brain's pick for your seat.
  - The tray shows a "Brain suggests" mark, so answering takes one click.
- **Upgrade** ("+", once per card). Sources:
  - the Diet's locked-Rare slot
  - **each City founded** (a dispatch next Plan)
  - Polytechnic

  Expect 1–3 per nation per game.
- **Shaping the Land deck** happens on the map (tiers, enhancements, Cities), not in menus.

### 2.5 Keywords
Only two: **Retain** and **Exhaust**. Reaction, Standing, Armed, Now and Order are all cut.

There are six types:
- Land (green)
- Decree (blue, with the estate crest)
- Measure (black, with the lane icon)
- Signature (gold)
- Rite (violet)
- Issue (red, with Resolve and Bite boxes)

The **step glyph** (D, 1–6) sits under the Energy gem. It tells you when the card happens, and it's the order cards appear on the reveal ticker.

### 2.6 The 42 cards
Pool R: S = starter, C = common, R = rare. Measures are by lane, Finds are F. Collide: **—** means it can't collide. "Mod" means it changes a contest but can't lose one.

| # | Card | Pool R | E | Effect (v2 text) | Upgrade | Step | Collide |
|---|---|---|---|---|---|---|---|
| 1 | Administration | S | 1 | +2 Works or Calm 1 | +3 / Calm 2 | 1 | — |
| 2 | Muster the Reserves | S | 1 | 1 Militia in an own region; 2 if at war in the snapshot | cost 0 | 1 | — |
| 3 | Drill | Army C | 1 | An army: +1 edge in its battles this round. If you set it to Hold, +1 field works | +1 morale | 1/5 | Mod |
| 4 | Forced March | Army C | 1 | An army gets a second movement tick; +1 weariness | no weariness | 4 | Yes: movement meetings |
| 5 | **Staff College** (new, replaces Change of Orders) | Army R | 1 | Retain. An army fights at the baseline pairing this round, whatever approach and posture meet | also +1 edge | 5 | Mod |
| 6 | Land Grant | Nob C | 1 | Settle adjacent wild land: −2 Works, **+2 Claim**; starts Restless | starts Loyal | 2 | Yes: Claim |
| 7 | Feudal Levy | Nob C | 1 | 1 Militia per tier-2+ Rural region (max 3). They disband at the next Diet unless you pay 1 Grain each there | max 4 | 1 | — |
| 8 | Hereditary Estates | Nob R | 1 | Exhaust: a Rural region permanently Harvests +1 and has +1 Grip | 2 regions | 1 | — |
| 9 | Trade Fair | Merch C | 1 | Sell up to 3 goods at the snapshot price, outside export capacity | up to 5 | 6 | Aggregate |
| 10 | Charter | Merch/Adm C | 1 | Exhaust: +1 route slot permanently; open 1 route with no Energy. A route to a rival is an offer it answers by dispatch next Plan | cost 0 | 1 | No: the rival must accept |
| 11 | Speculation | Merch R | **1** (was 0) | Retain. Buy up to 3 of one good at the snapshot price (no +1), or sell 3 at price +1 | up to 5 | 6 | Aggregate |
| 12 | Foundry Contract | Ind C | 1 | Field Artillery or Engineers at an Industrial region, −2 Works | Materiel free | 1 | — |
| 13 | Rail Bonds | Ind C | 1 | A Rail with no Works (Materiel paid); +1 Works | 2 Rails | 1 | — |
| 14 | Mass Production | Ind R | 1 | Each Industrial region you Work this round: +2 Works | also Industrial Harvest +1 | 1 | — |
| 15 | Overtime | Work C | 0 | +3 Works; Workers Complaint (−1 at the next Diet) | +4 | 1 | — |
| 16 | Union Pact | Work C | 1 | **Choose at play:** resolve a Strike or Bread Riots in hand free, or +3 Works | both | 1 | — |
| 17 | Cooperatives | Work R | 1 | Exhaust: a Homestead token now; from now on a token needs a Grain surplus of 2, not 3 | 2 tokens | 1 | — |
| 18 | Sermon | Clergy C | 1 | Resolve 1 issue in hand at no other cost | cost 0 | 1 | — |
| 19 | Charity | Clergy C | 1 | Calm 2 own regions, 1 Grain each | Calm 3 | 1 | Nets against rival strain at Realm |
| 20 | Sanctuary | Clergy R | 1 | Exhaust: a region is permanently Warded and has +1 Grip | + a neighbour | 1 | — |
| 21 | Lecture Circuit | Acad C | 1 | Draw 2 from either deck, then prepare 1 | draw 3 | **D** | — |
| 22 | Expedition Grant | Acad C | 1 | Survey at range 3, no Gold; its find dispatch offers 3 | cost 0 | 2 | Per the Survey rule |
| 23 | Polytechnic | Acad R | 1 | Exhaust: upgrade 2 Court cards (Signature and Rites allowed), picked now; live from the next draw | 3 cards | 1 | — |
| 24 | Royal Decree | Crown C | 1 | +2 Works and Calm 1 | +3 Works | 1 | — |
| 25 | Envoys | Crown C | 1 | Two Sways at +1, no Gold. Either may target any polity you have a route to in the snapshot | +2 each | 3 | Sums vs rival Sways |
| 26 | Coronation | Crown R | 2 | Exhaust: +3 Renown; Calm all Restless regions; 3 estates come forward at the next Audience | cost 1 | 1 | — |
| 27 | Hydrographic Survey | Adm C | 1 | Launch a Voyage at −2 Gold; it arrives 1 round sooner | also Surveys the landing site | 1→U | Landing (Seas) |
| 28 | Naval Estimates | Adm R | 1 | Commission a ship at −3 Works; you may give it a move order in this Plan | Materiel free | 1/4 | Movement |
| 29 | **Sealed Orders** (new, replaces Informers) | Chanc C | 1 | Rivals' next 2 snapshots show "?" for the strength of your armies, fleets and forts. Scouts and Dossiers still see true values | 3 snapshots | 1 | Mod (information) |
| 30 | Black Chamber | Chanc C | **1** | +3 Security this round and next | cost 0 | 1 | Mod (ops in 3) |
| 31 | Secret Police | Chanc R | 1 | Counter-intelligence (expel all foreign agents, name their owners); Calm 1; +2 Security this round and next | cost 0 | 1 | Mod: networks wiped before step 3 |
| 32 | War Bonds | Money | 0 | Exhaust: +6 Gold; gain Debt Due; +2 weariness | — | 1 | — |
| 33 | War Taxes | Money | 1 | +4 Gold; Merchants Complaint | — | 1 | — |
| 34 | Call to Arms | Men | 1 | This round, up to 3 Line musters cost −2 Works each; Workers Complaint | — | 1 | — |
| 35 | Levée en Masse | Men | 1 | Exhaust: 2 free Militia in a region you name now, at Home this round and the next 2; +2 weariness | — | 1 | — |
| 36 | Patriotic Appeal | Will | 1 | Exhaust: −2 weariness, +1 Renown | — | 1 | — |
| 37 | Martial Law | Will | 1 | −3 weariness; Complaints from 2 estates you name | — | 1 | — |
| 38 | Total War | Will | 2 | Exhaust: no forced peace for the rest of the game; every non-Army estate −1 at each Diet | — | 1 | — |
| 39 | Lost Library | F | 0 | Exhaust: draw 3 from either deck | — | **D** | — |
| 40 | Old Map | F | 0 | Exhaust: launch a Voyage for no Gold | — | 1→U | Landing (Seas) |
| 41 | Folded Hour | F | 0 | Exhaust: +1 Energy this Plan (may reach 5) | — | **D** | — |
| 42 | Living Legend | F | 1 | Retain, Exhaust: an army gets +2 edge this round; +1 Renown if it wins a battle | — | 5 | Mod |

**Totals.**
- 27 cards can't collide (D or 1).
- 7 enter a contest they can lose: Forced March, Land Grant, Expedition Grant, Envoys, Hydrographic Survey, Naval Estimates, Old Map.
- 6 modify contests: Drill, Staff College, Sealed Orders, Black Chamber, Secret Police, Living Legend.
- 2 are aggregate market cards: Trade Fair, Speculation.

**Rewrites for timing, conditionals or reactions:**

| Card | Problem | Fix |
|---|---|---|
| Change of Orders | Reaction | Cut; replaced by Staff College |
| Black Chamber | Reaction | Now planned defence: +3 Security this round and next; cost 1 |
| Secret Police | "until your next turn" | "this round and next" |
| Informers | Overlapped Gold recruiting | Cut; its slot goes to Sealed Orders, a simultaneity-native information card |
| Union Pact | "else" | Choose at play |
| Hydrographic Survey | "your next Voyage" | Launches its own Voyage |
| Drill, Living Legend | "next battle" | "this round" |
| Naval Estimates | "may act this turn" | A move order given in this Plan |
| Speculation | Limit order | Snapshot price, Retain; cost 0 → 1 |

**Defence still has cards:**
- Staff College insures against a bad posture guess.
- Black Chamber and Secret Police set Security before operations roll.
- Sealed Orders denies rivals information.
- Muster the Reserves and Feudal Levy raise defenders blind.

**Other families on this engine, with default step rules for their owners:**
- **Rites:**
  - **D:** Wizard University.
  - **1:** Runecarvers, Necromancers, Druid base, Fey Grove calm, Storm-Callers base, Hedge-Wizards, Alchemists, Clerics base.
  - **2:** Shamanic overchannel (Survey).
  - **3** (hostile acts land before Movement, so a Tempest or "loses its next move" always works): Druid overchannel (Ravage), Fey Grove overchannel, Tempest, Sisterhood, Mind Takers.
  - **5:** Sorcerer's Tower, Siege Trigonomancers, Clerics' Rift closing.
  - **6:** Syndicate.
- **Relics:**
  - **D:** Iron Crown's Energy.
  - **1:** Saint's Finger, Star Chart, Iron Crown's calm.
  - **5:** Drowned Bell.
  - An invoked relic resolves before a Steal in step 3.
- **Signatures:** the same rule, by effect.
- **Issues:** Resolve at step 1, Bite at Upkeep.

### 2.7 Is Plan interesting within 120–150 s? (confidence: medium)
A typical hand is 5–6 cards against 3–4 Energy, plus army orders competing for the same Energy. Every round asks four questions:
1. Which 3 of 5–6 to play?
2. Which face of each Land card?
3. Safe (step 1) or contested (steps 2–5)?
4. What to keep (Retain or capital)?

Time budget: dispatches 10–15 s, cards 50–80 s, armies 20–40 s.

Desk cards add choices, so the hand is **capped at 8**. Excess draws are lost.

The UI shows a **Ledger preview**: projected Works, Gold and goods after step 1. Step 1 can't conflict, so the preview is exact. Only contests stay uncertain.

## 3. Interfaces
- **Round flow:**
  - Adds step D.
  - Dispatch tray with Brain defaults.
  - Hand cap 8.
  - Reveal ticker ordered by step glyph.
  - Diet 90 s.
- **Society:**
  - Ministers from Diet 6, plus Early Minister.
  - All seats get 4 Energy at round 10.
  - Gift = 2 Commons + Rare/Upgrade, or Retire, with a Retire cap.
  - "−1 at the next Diet" costs are queued **Complaints**.
  - Coronation's Audience effect.
  - Govern enacts Laws.
- **Growth:**
  - Land Grant's +2 Claim on top of the Claim formula.
  - Calm and strain net at Realm.
  - Envoys sum in Influence.
  - Failed-order refund (Works → leftover).
  - Whether Survey sites are exclusive. I prefer not: each surveyor gets its own find.
- **Economy:**
  - Market trades at the snapshot price.
  - Trade Fair sells outside capacity.
  - Charter's rival route is offer-and-accept.
  - Each City founded = 1 upgrade.
- **Military:**
  - Staff College's baseline-pairing rule.
  - Drill and field works.
  - Forced March gets a second tick.
  - A new ship takes a move order the round it's built.
  - Sealed Orders' "?" strengths. Brain uses the last seen value +20%.
- **Arcane/intrigue:**
  - Counter-intelligence and Security resolve at step 1, before operations at step 3.
  - Dossier reveals the hand.
  - The rite and relic step table above.
  - Finds come as dispatches.
- **Nations:**
  - Every Signature needs a "+" line and a step glyph.
  - Hanlin and Tavaru draws are step D.

## 4. Offsets
| Mechanic | If you skip it / how to push back |
|---|---|
| Retire and thinning | Take Gifts for a wider toolbox. The 2-Court quota and the 5-card floor cap what a slim deck gains |
| Upgrades | Gifts instead. Without Cities, upgrades come from the locked-Rare slot |
| 4th Energy | 4 for all from round 10. Before that, use Retain, zero-cost cards with prices, and Folded Hour |
| Contested cards | Failed cards return, so you lose tempo, not the card. Rivals see your Court list and can out-Claim you |
| Defensive cards | An attacker's Scout or Dossier sees through Sealed Orders. Staff College only cancels the guess; it doesn't win the fight |
| Trade Fair, Speculation | Prices are public. Rivals sell into the same price, and the net moves it against the crowd. Embargo |
| Measures | Retire instead, or stay at peace |

**Dominant safe plans, checked:**
1. *Play only step-1 cards.* They never fail, but contested cards are stronger per Energy (+2 Claim, two free Sways) and come back when they fail. **Target: step-1 share of Court plays at 50–70%.**
2. *Always play defence.* It costs Energy and a Court slot every round you're not attacked.
3. *Hoard Retain cards.* Retained cards eat their deck's refill quota.

## 5. Cuts and simplifications
- **Cut:**
  - the Reaction keyword
  - Armed and Standing slots
  - Now/Order tags
  - Change of Orders, Informers
  - Speculation's limit order
  - `recall`
  - every "next turn" wording
- **Zero-cost cards:** from 6 to 5.
- **Keywords:** 2. **Card types:** 6.
- **One new concept:** step D.

## 6. Test targets (sim, 4 seats)
| Stat | Target |
|---|---|
| Court plays per nation-round | 1.0–1.4 |
| Court cards discarded unplayed | 25–45% |
| Card orders failed (`orders_failed`, card subset) | ≤10% |
| Step-1 share of Court plays | 50–70% |
| Retires per nation | 1–3; upgrades 1–3 |
| Court size at end | 8–12 |
| `first_fourth_round` | 60–80% of nations by round 9 |
| Any card's pick rate when offered | 5–60% |
| Staff College battle-win delta | ≤ +12 percentage points |
| Black Chamber ops success drop | 15–30 points |
| Hand at cap 8 (draw lost) | <5% of rounds |
| Rounds with fewer than 2 meaningful options | <10% |
| Human Plan time (playtest) | median ≤90 s; dispatch defaults <15% |

New stats: `play_c_<card>`, `card_step_share`, `card_failed_<card>`, `offer_taken/retired/upgraded`, `dispatch_default`, `retain_held`, `hand_cap_lost`.

**CPU (`Brain.plan`):**
1. Answer the dispatches.
2. Play Desk cards first, then plan the rest of the hand.
3. Discount a contested card by P(contest), estimated from rivals' snapshot adjacency, Energy, hand size and public Court list.
4. Value defensive cards by `threat_map`.
5. Hold Speculation until the snapshot price is ≤ base − 1 to buy, or ≥ base + 2 to sell.
6. Offer value = value × expected plays; Retire when the gain on the worst card is larger.

## 7. Risks and open questions
- **Staff College may flatten the posture guess.** Fallback: the defender gets the baseline only against a Flank.
- **Sealed Orders adds a "?" state** to the snapshot UI and to Brain. If it's confusing, cut it back to Informers.
- **Desk draws mid-Plan** strain the timer. Fallback: draws arrive at the next refill instead.
- **Brain-default dispatches** might feel like lost agency. The alternative default is "decline".
- **The 2-Court quota is still the key dial.** If Court plays fall below 1.0, raise it to 3 at 4 Energy.
- **The round-10 universal 4th Energy** shortens the earned window to rounds 6–9. Society may want a Minister perk to stay distinct.

# Card engine: deck, hand, offers and every action card

Designer: card engine (round 2). Fits MERGED_v1 and reopens nothing in it except two small points, flagged in §4 (when the first Minister can be appointed, and relics held in a Reliquary instead of the hand).

## 1. Current state

**Deck.** `rules.setup` builds one mixed deck: one `R:` card per owned region (3 at start: the capital and 2 lordships), plus the Signature, 2× Ministry and Call-up. That's 7 cards. `start_turn` draws *up to* `RULES.hand` = 5 (+1 Academy tier, +1 Great Orrery, + `prepare`). `end_turn` discards everything except issues flagged `retain` (Debt Due, Demonic Breach, Nationalist Surge). No action card actually uses Retain. Energy is 3; a 4th comes from any of three hidden flags (`p.fourth`: ministry capstone, 4 Cities, the Grand Difference Engine), capped at `max_energy` 4.

**Cards in.** Estate tier 1 offers a pick of 1 from 3, and every 2 rounds the most pleased estate offers another (`society.estates_round`). That comes to 31.5 offers per game (about 8 per nation), and the CPU always takes one (`pick_card` never declines). War measures (`society.gd:232`) give 1.3–1.6 offers per game, and War Bonds is half the picks. Finds add 6 cards (`society.gd:398`). New regions go to the discard pile (`_take_region`). Issues go to the discard pile.

**Cards out.** The only way out is Exhaust, on 18 of the 60 cards. That's 15 per game, about 4 per nation. There is no retire and no upgrade. `recall` and `cycle` exist only as enhancement effects (`enh_cycle` 1/game).

**Play.** `card_cost`: a region card costs 1 (+1 Restless, +1 Strike/Scandal). An action card costs the first field of its `CARDS` entry, 0 or 1. Fourteen cards cost 0, and the CPU's `play_hand` adds +50 to anything free, so those cards are never a decision (`free_plays`). Only Debt Due can be played to resolve an issue.

**Stats (4 seats, per game, whole table).** Action plays 76 against about 130 region plays (orders 24, signature good 34, expand 23, commission 10, voyage 7, route 7.5, …). That's about 1 action card per nation per turn. Energy spent: 203 of about 216. Land grows from 3 to 7.5 to 10.6 to 12.6 to 15.7 regions per nation (`land_r4..16`, `end_regions_sum`). The end deck is about 16 land + 4 starters + 8 gifts + 1.5 finds − 4 exhausted ≈ 26 cards, so any given action card shows up about once every 5 turns.

## 2. Problems (against the six criteria)

| Problem | Fails |
|---|---|
| Deck shaping doesn't exist. Every offer is taken, nothing can be removed or improved, and so the deck just grows. In a roguelike deckbuilder the core skill is missing. | 1 Interesting, 4 Decision space |
| One mixed deck. Land climbs from about 40% to about 60% of the deck, so action cards and Gifts get diluted exactly when the empire is big enough to use them. A small nation sees its Gifts twice as often as a big one. | 4, 6 Integrated |
| 9 of the 60 cards are Policies. Laws now replace them as a 1-Energy action. Another 12 cards are flat "+Gold/+Works" with nothing that scales with state (Ministry, Factory Act, War Taxes, Alchemist's Gold, …): one approach, used every time. | 1, 4 |
| 14 cards cost 0 and get the CPU's +50 bonus. Playing them is autopilot. | 1 |
| Many cards duplicate rules the merged design now gives everyone: units (Alpine Corps, Pontoon Bridge, Mamluk Regiment, Mercenary Band, Mathematics of Artillery), Invest, Rented Barns, Cargo Hold (substitute goods are gone). | 3 Comprehensible, 6 |
| No card works on the defender's side. Battles and spy operations give the target nothing to play. | 1, 5 Offsettable |
| The 4th Energy has three hidden sources. MERGED_v1 makes it one (the first Minister), but that Minister is reachable at the round-3 Diet by nearly everyone, so it turns into a flat step. | 1, 3 |
| Issues cannot be resolved from the hand (only Debt Due can). MERGED_v1 needs a Resolve verb on every issue. | 6 |

## 3. Proposal

### 3.1 Two decks, one hand
Each nation keeps a **Land deck** (its region cards) and a **Court deck** (Decrees, Measures, Signature, Rites, Issues).

- **Refill at turn start:** draw until you hold **3 Land + 2 Court**. A card you kept with Retain counts toward its own deck's number. From **12 regions** on, Land refills to **4**: a wide empire gets more choice, not more Energy.
- **Issues don't take a slot.** When you draw one, it goes to the hand and you draw another Court card. You pay for an issue by resolving it, not by losing a card.
- **Bonus draws** (prepare, Lecture Circuit, Academy Minister, Hanlin Mandarinate, a Cycle enhancement) come from whichever deck you choose, card by card.
- **End of turn:** discard everything except Retain cards. Issues still in hand Bite, then go to the discard pile (they come back until resolved). Persistent issues (Debt Due, Fey Debt, Nationalist Surge) stay in hand.
- **The capital card has Retain** and a fifth face, **Govern** (1 Energy: enact or repeal a Law). Every City card gets Govern too. Holding the capital trades a fresh Land draw for a sure card.
- `recall` is cut. Cycle stays as plain card text ("discard up to N, draw that many from the same decks").

Why two decks: land can't swamp actions and actions can't swamp land. Whatever the empire's size, Court cards arrive at exactly 2 per turn. A bigger Court deck dilutes your *own* best Decrees, and that is what makes thinning matter. Expected plays are about 2 Land + 1.2 Court per turn, close to today's 63:37 split.

### 3.2 Energy curve
- 3 Energy. The 4th comes **only** from your first Minister, and Ministers can be appointed **from the round-6 Diet** (flagged to Society). Most nations reach 4 between rounds 6 and 9, and a nation that never builds a Support-5 estate stays at 3. That is the curve's real decision.
- Max 4. One-shot +1 Energy effects (Folded Hour, the Iron Crown relic) may go to 5 once in a turn.
- Region cards cost 1, +1 if the region is Restless or worse. Decrees cost 0–2. There are only 6 zero-cost cards, and each has a price printed on it.

### 3.3 How cards enter the deck
**One offer rule:** *every offer is face up. Take one card, or Retire one card from your Court deck instead.*

| Source | When | Offer | Per nation per game (war / trade / build / explore) |
|---|---|---|---|
| Diet Gift | each Diet, champion's estate | its 2 Commons + its Rare (if that estate is at Support 5+ after the Diet) or else "Upgrade 1 card" | 4 / 4 / 4 / 4 (after about 1 retire) |
| War Measures | first time weariness reaches 3, 6, 9 | one card from each lane (Money, Men, Will) | 2 / 0.4 / 0.3 / 0.5 |
| Finds | Survey (pick 1 of 2) or Delve (pick 1 of 2) | Near: Lost Library, Old Map. Dark: Folded Hour, Living Legend | 0.5 / 0.5 / 0.5 / 2 |
| Rites | each allied circle (no choice) | its Rite card; it leaves the deck while favour is below 2 | 1 / 1 / 1.5 / 2 |
| Issues | Bites, Disaffection, Debts | n/a | 4 / 3 / 3 / 4 in, about 70% resolved |
| Relics | finds, steals, capital seizure | go to the **Reliquary**, not the deck | 0.2 / 0.2 / 0.2 / 1 |

**Court deck size:** starts at 4 (Signature, Administration ×2, Muster the Reserves) and ends at about **9–12** after 2–4 Exhausts and 1–3 Retires. **Land deck:** 3 → about 16.

### 3.4 Thinning and upgrading
- **Retire** (permanent removal) comes only as the alternative to an offer: about 8 chances per game. It can't hit the Signature or an issue. The obvious first targets are the starters. That's the Slay the Spire "remove a Strike" skill.
- **Exhaust** is self-thinning on one-shots and permanent effects.
- **Upgrade** marks a card "+" and gives it the improved line from §3.6. Sources: the Diet's third slot while the Rare is locked, **each City founded** (upgrade 1 Court card), and the Polytechnic Decree. A card can be upgraded once. Expect 1–3 upgrades per game.
- **Shaping the Land deck** happens on the map, not in the card menu: tiers and enhancements improve region cards, Cities add Govern, and the 12-region refill offsets the dilution that comes with size.

### 3.5 Types, keywords, visual grammar
**Six types, each with its own banner colour:** Land (green), Decree (blue, with the estate's crest), Measure (black, lane icon), Signature (gold), Rite (violet, school glyph, "2 mages"), Issue (red, with Resolve and Bite boxes).

**Three keywords:**
- **Retain:** stays in hand at end of turn.
- **Exhaust:** removed from the game when played.
- **Reaction:** play it on another nation's turn when its trigger happens. It must be in your hand, which is why Reaction cards also have Retain.

Issues follow their type rule (Resolve / Bite). Ethereal is not needed.

**Card face:**
- Energy gem top left, with goods, Gold or mage costs as icons beside it.
- Type banner, then a bold keyword line, then text.
- Rarity border: bronze for Starter, silver for Common, gold for Rare. A "+" and a hatched border mark an upgrade.

### 3.6 Card list (42 Decrees and Measures, down from 60)
C = Common, R = Rare, S = Starter, F = Find, M = Measure.

| Card | Estate | R | Cost | Effect | Upgrade |
|---|---|---|---|---|---|
| Administration | — | S | 1 | +2 Works or +2 Gold | +3 |
| Muster the Reserves | — | S | 1 | raise 1 Militia in any own region (2 at war) | cost 0 |
| Drill | Army | C | 1 | an army: +1 edge next battle; if it Holds, +1 field works | also +1 morale |
| Forced March | Army | C | 1 | an army moves again and may attack; +1 weariness | no weariness |
| Change of Orders | Army | R | 0 | Reaction, Retain, Exhaust: when an army or fort of yours is attacked, set its posture after the approach is revealed | not Exhaust, costs 1 |
| Land Grant | Nobility | C | 1 | Settle adjacent wild land at half Works; it starts Restless | starts Loyal |
| Feudal Levy | Nobility | C | 1 | 1 Militia per tier-2+ Rural region (max 3); at the next Diet, keep each for 1 Grain or disband it | max 4 |
| Hereditary Estates | Nobility | R | 1 | Exhaust: a Rural region permanently Harvests +1 and has +1 Hold against defection | also a second region |
| Trade Fair | Merchants | C | 1 | sell up to 3 goods at market price, outside export capacity | up to 5 |
| Charter | Merchants/Admiralty | C | 1 | Exhaust: +1 route slot permanently and open a route now | cost 0 |
| Speculation | Merchants | R | 0 | Retain: buy up to 3 of one good at price (no +1), or sell 3 at price +1 | up to 5 |
| Foundry Contract | Industrialists | C | 1 | raise Field Artillery or Engineers at an Industrial region, −2 Works | Materiel free too |
| Rail Bonds | Industrialists | C | 1 | build a Rail with no Works (Materiel still paid); +1 Works | two Rails |
| Mass Production | Industrialists | R | 1 | this turn each Industrial card Worked gives +2 Works | also Industrial Harvest +1 |
| Overtime | Workers | C | 0 | +3 Works; Workers −1 at the next Diet | +4 |
| Union Pact | Workers | C | 1 | resolve a Strike or Bread Riots for free, else +3 Works | also draw 1 |
| Cooperatives | Workers | R | 1 | Exhaust: a Homestead token now; for the rest of the game a token needs a Grain surplus of 2, not 3 | two tokens |
| Sermon | Clergy | C | 1 | resolve one issue in hand at no other cost | cost 0 |
| Charity | Clergy | C | 1 | Calm 2, paying 1 Grain each | Calm 3 |
| Sanctuary | Clergy | R | 1 | Exhaust: a region is permanently Warded (it cannot tear) and has +1 Hold | also one neighbour |
| Lecture Circuit | Academy | C | 1 | draw 2, prepare 1 | draw 3 |
| Expedition Grant | Academy | C | 1 | Survey at range 3 for no Gold; pick from 3 finds | cost 0 |
| Polytechnic | Academy | R | 1 | Exhaust: upgrade 2 cards (Signature and Rites allowed) | 3 cards |
| Royal Decree | Crown | C | 1 | +2 Works and Calm 1 | +3 Works |
| Envoys | Crown | C | 1 | two Sways at +1, no Gold; either may target anyone you have a route to | +2 each |
| Coronation | Crown | R | 2 | Exhaust: +3 Renown, Calm all Restless regions; 3 estates come forward at the next Diet | cost 1 |
| Hydrographic Survey | Admiralty | C | 1 | your next Voyage this round: −2 Gold, arrives 1 round sooner | also Surveys the landing |
| Naval Estimates | Admiralty | R | 1 | commission a ship at −3 Works; it may act this turn | Materiel free |
| Informers | Chancery | C | 1 | recruit a spy for 1 Gold; draw 1 | cost 0 |
| Black Chamber | Chancery | C | 0 | Reaction, Retain: when an operation targets you, +3 to your roll | +5 |
| Secret Police | Chancery | R | 1 | Counter-intelligence now; Calm 1; +2 Security until your next turn | cost 0 |
| War Bonds | Money | M | 0 | Exhaust: +6 Gold; gain Debt Due; +2 weariness | — |
| War Taxes | Money | M | 1 | +4 Gold; Merchants −1 at the next Diet | — |
| Call to Arms | Men | M | 1 | this turn up to 3 Line musters cost −2 Works each; Workers −1 at the next Diet | — |
| Levee en Masse | Men | M | 1 | Exhaust: 2 free Militia a round for 3 rounds; +2 weariness | — |
| Patriotic Appeal | Will | M | 1 | Exhaust: −2 weariness, +1 Renown | — |
| Martial Law | Will | M | 1 | −3 weariness; two estates of your choice −1 at the next Diet | — |
| Total War | Will | M | 2 | Exhaust: no forced peace for the rest of the game; every non-Army estate −1 at each Diet | — |
| Lost Library | Find | F | 0 | Exhaust: draw 3 | — |
| Old Map | Find | F | 0 | Exhaust: launch a Voyage for no Gold | — |
| Folded Hour | Find | F | 0 | Exhaust: +1 Energy (may reach 5) | — |
| Living Legend | Find | F | 1 | Retain, Exhaust: an army gets +2 edge next battle; +1 Renown if it wins | — |

**Gift pools:** each estate has 2 Commons + 1 Rare (Charter is shared by Merchants and Admiralty).

**Why each card passes the six tests:**
- Each card either scales with a state variable (Rural tiers, Industrial cards in hand, issues held, market price, weariness) or adds a verb the land faces lack: Reactions, permanent region upgrades, deck upgrades, an off-range Sway.
- Each zero-cost card has a printed price (Support, weariness, Exhaust) or a timing condition.

**Other card families (owned by other domains, using this engine):**
- 15 Rites (MERGED §Arcane). Upgrade: overchannel adds +1 strain, not +2.
- 16 Signatures (Nations). Each needs an upgrade line, for example "both effects at +1 each".
- 9 Issues (MERGED §Society). Every issue gets a Resolve face, played for its printed cost.

### 3.7 Audit of all 60 current cards
| Card | Verdict | Reason |
|---|---|---|
| Alchemist's Gold | cut | flat +5 Gold; the Treasure find and the Alchemists rite cover it |
| Alpine Corps | cut | it is Light Infantry's job now |
| Black Chamber | rewrite | flat +spy → defensive Reaction |
| Bonded Warehouses | → Law | Laws replace Policies |
| Call-up | rewrite | → Muster the Reserves (starter) |
| Cargo Hold | cut | substitute goods are gone |
| Charity | keep | Calm now costs Grain: a real trade |
| Charter | keep | permanent slot plus a route; shared by two estates |
| Conscription Act | → Law | Law "Conscription" |
| Drainage Act | → Law | already a Law |
| Drill | rewrite | ties to Hold and field works |
| Envoys | rewrite | absorbs Missionaries (Sway at range) |
| Expedition Grant | rewrite | absorbs Survey Ship, Occult Inquiry and Translation of Grimoires into one Survey card |
| Factory Act | → Law | its Works moved to Mass Production |
| Folded Hour | keep | rare tempo find |
| Forced Labour | cut | a Works dump that duplicates Overtime; old war-measure lane |
| Forced March | keep | adds a weariness cost |
| Foundry Contract | keep | ties to the Industrial muster affinity |
| Giant for Hire | merge | → Living Legend (MERGED: Giants become events) |
| Granary Act | → Law | |
| Hunting Party | cut | vague Sway + Renown; Envoys does it |
| Hyperbaric Calculus | cut | a Policy with no Law slot and no job |
| Informers | keep | cheaper spies, with draw |
| Invest Abroad | cut | the Trade face on region cards does Invest |
| Land Grant | rewrite | the Settle verb, with a Restless trade-off |
| Lecture Circuit | keep | the one pure draw card |
| Levy of the Lords | rewrite | → Feudal Levy, scales with Rural tiers |
| Lost Library | keep | find |
| Mamluk Regiment | cut | national units are variants now |
| Martial Law | keep | Will-lane Measure (MERGED) |
| Melt the Bells | cut | old lane; Clergy cost with a Steel/Fuel payout that no longer exists |
| Mercenary Band | cut | the universal mercenary rule covers it |
| Ministry | rewrite | → Administration, a deliberately weak starter to retire |
| Missionaries | merge | → Envoys |
| Nationalize the Foundries | cut | not a Law; Materiel can be bought now |
| Occult Inquiry | merge | → Expedition Grant (Survey reveals circles) |
| Old Map | keep | find: a free voyage |
| Overtime | rewrite | +3 Works for a Workers Support cost at the Diet |
| Patriotic Appeal | keep | Will-lane Measure |
| Pontoon Bridge | cut | it is the Engineers' job |
| Rail Bonds | keep | absorbs Road Building |
| Rationing | cut | food shortage is answered by market buying |
| Rented Barns | cut | the shared warehouse replaces it |
| Requisition | cut | Pillage already takes production |
| Road Building | merge | → Rail Bonds |
| Royal Decree | keep | Works plus Calm |
| Secret Police | rewrite | the Counter-intelligence card |
| Seize Private Enterprise | cut | old lane, substitute goods |
| Sell the Colonies | cut | no colony upkeep crisis left to sell out of |
| Sermon | rewrite | resolves any issue (the Resolve verb) |
| Smuggled Cargo | rewrite | → Speculation (market timing, Retain) |
| Strategic Reserve | cut | a Policy with no Law slot |
| Survey Ship | merge | → Expedition Grant / Hydrographic Survey |
| The Mathematics of Artillery | cut | it is Artillery's job |
| Total War | keep | Will-lane Measure |
| Trade Fair | rewrite | a sale outside capacity, not flat Gold |
| Translation of Grimoires | merge | → Expedition Grant |
| Union Pact | keep | resolves the Workers' issues |
| War Bonds | keep | Money lane; its Debt makes it a cost |
| War Taxes | keep | Money lane, repeatable, with a Merchants cost |

**New cards:** Change of Orders, Hereditary Estates, Speculation, Mass Production, Cooperatives, Sanctuary, Polytechnic, Coronation, Hydrographic Survey, Naval Estimates, Call to Arms, Levee en Masse, Living Legend.

### 3.8 CPU
- **Offer value.** A card's value = `eff_value × expected_plays`, where expected_plays = rounds_left × 2 / (court_size + 1). Compare it with the **Retire value** = (mean court value − worst card value) × rounds_left × 2 / court_size. Retire when that is higher. Upgrade: pick the card with the highest Δvalue × expected_plays.
- **Drop the +50 free-play bonus.** Zero-cost cards are scored as value − printed price (a Support point is about 1.2 Gold, a weariness point about 1.5).
- **Retain.** Hold the capital card when its best face is below its own average. Hold Speculation until price ≤ base − 1 (buy) or ≥ base + 2 (sell).
- **Reactions.** Hooks in `battle` (after the approach is revealed, pick the counter-posture from the 2×3 table) and in `intrigue.operation`. Always play them when they improve the expected result.
- **Refill quota.** The draw is automatic. The CPU picks the deck for bonus draws by comparing average remaining value per deck.
- **New stats:** `play_c_<card>`, `offer_taken/retired/upgraded`, `court_size_end`, `land_size_end`, `reaction_played`, `dead_cards` (discarded unplayed, by type), `first_fourth_round`.

## 4. Interfaces
- **Society:**
  - Change: Ministers can be appointed **from the round-6 Diet** (MERGED lets round 3 do it, which makes the 4th Energy universal at round 3). This is the only Society rule I reopen.
  - The Diet Gift format (2 Commons + Rare/Upgrade, or Retire) and the 10 Gift pools above.
  - "−1 at the next Diet" costs are queued Agenda entries, consistent with "Support moves only at the Diet".
  - The capital and City **Govern** face enacts Laws.
  - Coronation brings 3 estates forward at the next Audience.
- **Economy:** Trade Fair and Speculation use the public price. Each **City founded upgrades 1 card**. Mass Production adds to the Works pool.
- **Military:** Reaction timing in battle (Change of Orders) once the approach is declared. Drill uses field works. Measure lane contents: MERGED names "Conscription" both as a Law and as a Men-lane measure, so I renamed the measure **Call to Arms**.
- **Growth/map:** Land Grant, Cooperatives (the Homestead threshold), Envoys at range, and the **Land refill rising to 4 at 12 regions**.
- **Arcane/intrigue:**
  - Rite cards use this engine.
  - The finds list: Lost Library, Old Map, Folded Hour, Living Legend.
  - Change: **relics sit in a face-up Reliquary**, not the hand, so they don't clog the 3+2 refill; invoking one costs 0 Energy. Spies and capital seizure take them from there.
  - A Dossier reveals the hand, which includes held Reactions.
- **Nations:** each Signature needs a "+" line. Hanlin's Mandarinate and Tavaru's "draw 1, prepare 1" draw from either deck.
- **VP:** no direct VP. War Bonds' Debt Due is −1 at the end if held. Relics stay at 2 Discovery. The card engine is VP-neutral.

## 5. Offsets
| Mechanic | If you don't pursue it |
|---|---|
| Retire / thin | You take more Gifts and keep a wider toolbox. The 2-card Court quota caps how much a slim deck gains; a thin deck simply draws its best Decree more often. |
| Upgrades | Gifts instead; a nation with no Cities gets its upgrades from the locked-Rare slot. |
| 4th Energy | Stay at 3 and use the Retain capital, zero-cost cards with prices, and Folded Hour. A 3-Energy nation plays its best 3 of 5–6 cards. |
| Reactions | The attacker's Scout or Dossier reveals the posture or the hand. With a Scout the attacker may call off and keep the Energy. |
| Speculation / Trade Fair | Prices are public, so rivals can sell into a spike; Embargo. |
| Measures | Decline (Retire instead) and stay at peace. They exist only at weariness thresholds. |
| Rites | No strain if never cast; Sanctuary and Wards. |

## 6. Risks and open questions
- **The Court quota of 2 is the key dial** (confidence medium). If action plays fall below about 1.0 per turn, try 3 Land + 2 Court with Court +1 at 4 Energy.
- **Retire rate.** If the CPU retires more than 4 times a game, decks get too thin and too strong. Cap: one Retire per Diet.
- **Reactions need an interrupt prompt** for humans in Godot. Add a "hold for reactions" option and a timer in online play. The CPU is trivial.
- **Two decks add a pile to the UI.** Mitigation: one hand, colour-coded, with two counters.
- **Upgrade text for 15 Rites and 16 Signatures** still needs writing; Nations and Arcane own it.
- **Hereditary Estates and Sanctuary** are permanent, which makes them strong on a capital. Watch their pick rate; if it goes above 60%, restrict them to non-capital regions.
- **Confidence:** high on two decks and offer-or-Retire, medium on the numbers, low on the Minister timing until the Society designer agrees.

4–8 players, about 2 hours, 18 rounds. This is the single authoritative v2 spec. It merges the eight v2 proposals and their eight cross-reviews; where a review settled a point, the review's text is used. Anything not restated here stands as in MERGED\_v1.

Two binding decisions shape everything:

1. **Simultaneous turns.** Every seat plans in secret against the round-start snapshot. All plans reveal together and resolve together.
2. **No timing mechanics.** No reactions, interrupts, initiative, seat order, Now/Order tags, first-come, conditional or limit orders. Inside a step everything happens at once. Conflicts are settled by published contest rules, then one tie ladder.

## 1. Summary of v2

- **One round, one shape:** Plan (secret, timed) → Reveal → Resolve (steps 0–5) → Upkeep (7 beats) → Diet every third round. Round length no longer grows with seat count.
- **Initiative, Armed/Standing slots, Now/Order tags, Reaction cards, the Scout call-off, Change of Orders and all limit orders are cut.** Sequential mode retires; hot-seat, online and sim share one pure `resolve_round`.
- **Standing orders persist:** postures, Watch posts, Security, market orders and fleet missions carry over until changed. An empty plan still defends.
- **One tie ladder everywhere:** incumbent, then lower Standing, then fewer regions, then stand-off. "First to" rewards are shared. No nation power touches the ladder.
- **Land claims split territories by strength** instead of a Works bid. You pay only for what you receive. Disputed regions and the tie Grievance are gone.
- **The market clears at one price per good per round** on all seats' orders. Nobody trades at a price they already know.
- **War needs one round of notice (ultimatum).** A declaration takes effect at Upkeep; armies cross from the next round. Ally calls arrive in time to strike in the first crossing round.
- **Land changes hands in war only by Cede.** Captured regions are occupied, Ravaged and revert if abandoned. Conquest scores ceded land held 3 rounds.
- **Movement runs in two ticks with battles inside each.** Meeting engagements, border swaps and melees have fixed rules. Reinforce names one region; Evade is a mission.
- **Spy operations are deterministic:** Pressure against Security plus the defender's hidden Watch posts. No dice. Sweep and Security are planned in Home.
- **Information has a ladder:** public snapshot → Network → Dossier (shows the hand and standing postures). Information never gives combat edge.
- **Scoring:** Coast Primacy replaces Landfall VP; Commerce locks after 3 Ledgers; the Works Ledger is renamed **Grandeur**; a 3rd wonder scores 1. Budget ≈116 VP per 4-seat table.
- **Catch-up without initiative:** the tie ladder, the Concert's secret Renown-weighted Censure vote, Caretaker (4th Energy from Diet 9), Last Bastion, two-front relief and a fully public snapshot.
- **Cards:** step glyphs (D, 1–5) replace tags; failed cards come back as next draws; Staff College and Sealed Orders replace Change of Orders and Informers.
- **Nations:** all 16 rechecked; ten powers rewritten for snapshot conditions, the claim list, the two-tick movement and the new intrigue rules.

## 2. The round

### 2.1 Phases and timers

| Phase | What happens | Online timer |
| --- | --- | --- |
| **Plan** | Answer dispatches; play cards; give army and fleet orders; set postures, Watch posts, market orders, offers. Hidden. Ready locks you in. | 120 s (rounds 1–3), 150 s after; 6-min personal reserve |
| **Reveal** | Every plan flips at once (covert orders flip face-down) | \~5 s |
| **Resolve** | Steps 0–5, watched together, skippable per client | 30–60 s |
| **Upkeep** | Ledger → Seas → Realm → War → World → Standings, as banners | \~15 s |
| **Diet** | Rounds 3, 6, 9, 12, 15: secret picks, revealed together. Final Session at 18 (no picks) | 90 s |

- **Ready earns nothing.** Timer expiry locks the current draft. A seat that misses two timers in a row is played by the CPU until its player acts again.
- The next Plan starts when every client has watched or skipped the Resolve, or after 60 s.
- **Hot-seat:** each human plans in turn behind a pass-the-device screen (90 s each), then the Reveal plays on the shared screen. Recommend at most 4 humans, CPUs filling other seats.
- **Pacing:** about 70 min of worst-case timers online; observed 75–100 min at any seat count. 18 rounds stay. A 12-round Quick game is a later option.

**Plan rules.**

- **Desk actions** (draw, prepare, +Energy) happen the moment you play them. They touch only your private hand and can't be taken back. Hand cap 8; excess draws are lost.
- **Plan ledger:** your own Home-step yields (Work, Harvest, own-card Gold) are credited as soon as queued and can be spent later in the same plan. They apply at Home. Home can't fail, so the preview is exact.
- **Legality** is checked against the snapshot when you plan, and again at the order's step. You can't chain your own orders across steps (no Settling Y on a pending claim on X). Adjacency, reach, "at war" and "at peace" read the snapshot.
- **All costs are escrowed at Lock.** A rival's Steal takes only from unescrowed stock.

### 2.2 Canonical resolve steps

Each step **gathers every effect from the state it started with, then applies them together.** No step reads seat order. Mnemonic: *agree, build, claim, persuade, march, trade.*

| # | Step | Contents, in sub-order |
| --- | --- | --- |
| 0 | **Accords** | Accepted and matched offers (peace, alliance, Cede); ally joins; queued Diet effects. Orders that now cross a peace line fail. |
| 1 | **Home** | Builds, Work/Harvest, musters, mercenaries hired, Commission, Laws (Govern), voyage launch, spy Recruit and Infiltrate, Sweep/Secret Police, Watch posts, Security cards, relic invokes, own-land rites, Rift closing by relic or rite, issue resolution, upgrades. Your own orders run in the order you queued them. |
| 2 | **Claims** | a. Embargoes. b. Settle, Land Grant, voyage landings, Surveys (split rule). c. Fallback pass: voyage fallback and free-neighbour pickups into what is still free. d. Route berths and rival routes, concessions, same-round wonder completions. |
| 3 | **Influence** | a. Operations and hostile rites (Fey Mist, Druid Ravage, Mind Takers, Sisterhood, Exorcise abroad). b. The push sum (Sway, Envoys, Incite, Calm, standing pushes) and the Lean tug-of-war; Sway on neutrals. c. Patron, then the annex check. |
| 4 | **Movement & Battles** | Tempest. Tick 1 moves (armies, fleets, Horrors), then tick-1 battles (land, sea, landings). Tick 2 moves, then tick-2 battles. Then Storm, Pillage, Bombard, only where the attacker still stands. |
| 5 | **Market** | One clearing price per good. Sell orders trimmed to stock left after Steal (not a failure). Bought goods arrive. |

**Upkeep beats.**

| Beat | Contents |
| --- | --- |
| **Ledger** | Production, route income, Grain and Gold upkeep, mercenary pay, admin, colony upkeep, leftover Works → Gold 3:1, overflow dumped as Glut, overdraft → Debt Due, Homestead tokens, Vantaro interest, Gold cap 25 last |
| **Seas** | Voyages advance; pirates follow their shown arrows and fight any Patrol fleet in the sea they enter |
| **Realm** | Strain summed → regions at 4+ tear into Rifts → all strain −1; next Horror targets posted; loyalty ladder (strain/relief, Unrest defects or riots); Last Bastion check |
| **War** | New declarations take effect; routes between belligerents stop; occupation reversion; siege progress; blockade; war score; weariness; ally calls, peace answers and war measures queued as dispatches |
| **World** | Neutral garrison growth, great-power sheds (announced a round ahead), era unlocks |
| **Diet** | When due (§6.6) |
| **Standings** | Projected VP frozen as next round's **Standing** |

### 2.3 Contest types

Every collision is one of these. Domains plug in numbers; they don't invent new kinds.

- **Additive:** Influence pushes, Sway on neutrals, Market, siege progress, Rift co-attack. Everything sums.
- **Split:** wild land claims (§5.1). Territories shared out, leftovers by strength.
- **Battle:** armies, fleets, Horrors (§3).
- **Separate:** operations. Each attacker resolves alone against the same Security; no crowd penalty.
- **Exclusive:** highest published strength wins, then the ladder:

| Exclusive contest | Strength |
| --- | --- |
| Leftover territory | Claim strength (§5.1) |
| Route berth | Gold offered (min 2) + 1 if relations 6+ + 2 if Patron (Charter +2) |
| Wonder completed the same round | Commission overpaid above cost |
| Neutral region whose garrison fell | Surviving power there |
| Unique Survey find | Claim strength on that region |
| Patron | Relations (6+ needed) |
| Rift credit | Surviving power in the Rift battle |
| Relic (two Great Steals) | Operation margin |
| Coast Primacy | Owned regions on the coast (2+ needed) |

### 2.4 The tie ladder

> When equal strengths compete for one exclusive thing:

1. The **incumbent** keeps it (owner, Patron, Lean holder, berth holder).
2. Otherwise the lower **Standing** wins (projected VP frozen at round start; round-18 Standing for end-game counts).
3. Otherwise the nation with fewer regions wins.
4. Otherwise a **stand-off**: nobody gets it, nothing changes, stakes are refunded as for a failed order. A stand-off territory stays wild; a stand-off Primacy scores for nobody.

> **"First to" rewards are shared:** everyone who qualifies in the same resolve gets the full reward (Landfall, landmark activation, first Intelligence success per type). **No nation power or card touches the ladder.** Awards still split ties as in v1. Harm aimed by a tie (Horror targets) falls on the higher Standing.

### 2.5 Failed orders

An order **fails** if it loses a contest or an earlier step made it impossible (target taken, army dead, peace signed at step 0, neutral annexed, Fey Mist).

- Gold and goods are refunded. Committed but unused Works become leftover Works (→ Gold 3:1 at Ledger).
- **Energy is spent.** That is the price of a guess and stops shotgun ordering.
- The card **comes back as one of your next draws** from its own deck (not extra hand size). A card that fails twice in a row is discarded.
- A partly carried-out order (a short land share, an army stopped by a meeting) is not a failure.
- The Resolve summary lists every failure with a one-line reason.

### 2.6 Dispatches and offers

Anything that would interrupt arrives in a tray at the top of the next Plan and shares its timer. Unanswered dispatches take a **fixed default**; the tray also marks Brain's suggestion.

| Dispatch | Default |
| --- | --- |
| Find (pick 1 of 2–3, or Retire a Court card) | Leftmost |
| Peace offer | Refuse (forced Accept at weariness 10) |
| Ally's call to war | Join |
| War measure (weariness 3, 6, 9) | None taken |
| City upgrade, relic seized, Diet queued choice | Leftmost |
| Declaration against you | Notice only |

- **Offers are plan orders.** There are no live offers during Plan. Chat binds nothing.
- **Matched offers execute at once:** if both sides submit compatible offers in the same Plan (white peace, identical terms, mutual alliance), they take effect at step 0 that round. Otherwise the recipient answers next Plan and an accepted deal takes effect at that round's step 0.
- Dispatches created in round 18 lapse.

### 2.7 Hidden and public information

| Public (snapshot) | Hidden until Reveal | Hidden always |
| --- | --- | --- |
| Map, owners, occupation, armies (unit count and type), fleets and missions, walls, works ("dug in" badge) | Postures and approaches, Watch posts | Hand contents (Network/Dossier excepted) |
| Gold, goods, warehouse, Renown, Energy max, deck and hand sizes, number of Retained cards, full Court card list and upgrades | Market orders, offers, declarations, all card plays | Covert orders (only effects show; attribution only if Exposed or Swept) |
| Works capacity (most Works a rival could raise), Industry | Security cards played | Who owns the foreign agents in your realm |
| Wars, alliances, relations, pending declarations, Standing and projected VP by source, locked vs at-risk bars |  |  |
| Voyages in flight (target coast and arrival round), Charts, pirate intent arrows, Horror targets, strain, Rifts, Reliquary, petitions and Support, price track and last round's orders |  |  |

- **Contested markers:** targeting something shows which rivals could reach it and their maximum strength. Intent stays a guess.
- **Reveal:** plan board (one row per nation, 3 s) → map intent layer (claims, pushes, army paths; contested targets pulse) → steps under one-line banners with contest chips ("Grain Vale split 2–1, Albis +1 adjacent"), battle cells, Standing deltas and power icons → your ledger card (successes, failures and why, refunds, dispatches), which stays open into Plan.

### 2.8 Determinism

- **`resolve_round(snapshot, plans, round_seed)` is pure.** Same inputs, same state on every peer, in hot-seat and in the sim.
- **Keyed RNG streams** replace the single `rng`: each draw is `hash(game_seed, round, purpose, key)`, keyed by battle region, (seat, deck), find, or haven. Adding a draw never shifts others. Intrigue uses no RNG.
- **Order independence** is enforced by gather-then-apply and a test: permuting seat ids must give identical results up to relabelling.
- **Online commit-reveal:** at Ready each client sends `hash(plan + salt)`; once all are in (host included), plaintext plans are sent, verified and resolved locally. Per-round state hash check. CPU randomness is seeded from a host secret committed at round start and revealed at Reveal.

### 2.9 Eras

| Era | Rounds | Opens |
| --- | --- | --- |
| Dawn | 1–3 | Core roster and ships, Settle, Sail, Sway, routes, Infiltrate, Sweep. No declarations before round 3 (first crossings round 4). Zaporova may attack neutrals |
| Ambition | 4–9 | Guards, Heavy Cavalry, Engineers, Monitor; attacks on neutrals; annexing; spy operations |
| Iron | 10–15 | Landship, Ironclad; great-power sheds at 10, 12, 14; great-power cores attackable and offer 3 berths |
| Twilight | 16–18 | No unlocks; pirates at full strength |

## 3. Military

### 3.1 Army orders

One order per army per round. **Orders persist:** an army you don't touch keeps its posture, siege or mission.

| Order | Energy | Notes |
| --- | --- | --- |
| **Stay** + posture (Hold, Counter, Withdraw, Reinforce) | 0 | Default |
| **March** 1 region (own, wild, ally's) | 0 |  |
| **Attack** an adjacent enemy region (at war) or neutral region | 1 | Choose Assault or Flank |
| **Storm** an adjacent walled region | 2 | Assault only; resolves after the ticks |
| **Invest** an adjacent walled region | 1 (first round only) | Persists until changed |
| **Pillage** an adjacent enemy region | 1 | Raider units only; the army doesn't move |
| **Land** from an adjacent sea | 1 + the attack | Needs Transports there |

- Units mustered or hired this round appear at Home. They defend this round but can't move with an army (Naval Estimates is the printed exception for ships).
- Every army has a **fallback** region: by default the adjacent own region nearest your capital with no enemy army in the snapshot. You may set it.

### 3.2 Movement and collisions

- **Tick 1:** every army, fleet and Horror takes its first step at once; then all tick-1 battles.
- **Tick 2:** only all-cavalry armies, Forced March, and fleets with tick 2 (all-Frigate, Dhows, Monsoon) move. An army that fought in tick 1 stops. A second step may attack only under Forced March. Then tick-2 battles.
- **Then** Storm, Pillage, Bombard, only where the attacker still stands. Siege progress waits for the War beat.

| Case | Result |
| --- | --- |
| A attacks a region where B's army stands | Normal battle; B's posture applies, plus B armies whose Reinforce names that region |
| A attacks a region with no army | Battle vs the garrison: 1 Militia per tier, +1 Line with Fort or capital. Garrisons always Hold; Flank gives no bonus vs garrisons or Walls |
| A and B (at war) enter the same region in a tick | **Meeting engagement** in the open: no cover, no works, approach and posture ignored. Winner takes the region |
| A and B (at war) swap across one border | Meeting engagement at the border. Winner completes its move; loser falls back |
| One side's armies, or co-belligerent allies, enter one region | Fight as one side; the largest army's approach applies |
| Nations not at war attack the same neutral | Both fight the garrison as one side. If it falls, the side with more surviving power there owns the region at once (ladder from step 2); others fall back. No battle between them |
| Three or more sides at war in one region (**melee**) | The strongest side fights all others as one side. If the others win and some are at war with each other, they then fight a meeting engagement |
| Armies of nations not at war | Never fight; may share wild or allied land |

**Retreat.** A losing attacker falls back to where it came from, or to its fallback if that was entered. A defender that loses or Withdraws goes to its fallback, or any free own neighbour if an enemy entered it this tick. No free region: the army **surrenders** (destroyed; enemy +2 war score). Pursuit losses as `battle.gd`. Winners never follow.

### 3.3 Postures and approaches

1 edge = ±8% damage; cap ±2 per side.

| Approach ↓ / Posture → | **Hold** | **Counter** | **Withdraw** |
| --- | --- | --- | --- |
| **Assault** | Defender keeps cover and works, +1 edge | Open fight: no cover, no works | Defender leaves intact before contact; attacker takes the region and +1 war score |
| **Flank** (needs Light Cav, Light Inf or Heavy Cav, or more units than the frontage) | Cover halved, works ignored; attacker +1 edge | No cover; defender +1 edge | Cut off: no cover, attacker +1 edge, full pursuit |

- **Reinforce** names **one** adjacent own region (Albis: or allied region) in Plan. If that region is attacked, the army joins its defence. Otherwise it stands as Hold without works. Two threats force the defender to guess.
- **Field works:** +1 per round in Hold if the army didn't move, 1 Gold each, max 2 (3 with Engineers). Any other posture resets works to 0. Works are public.
- **Postures persist and are hidden,** except: works show; a **Scout** (Light Cavalry, Balloon Corps) shows the standing postures and works of every adjacent enemy army (the owner sees an eye marker); a **Dossier** shows all of them. **No edge from information.**
- A Sealed Orders "?" army counts as Flank-capable.
- **Neutral kingdoms:** garrisons grow 1 Line every 5 rounds (cap 4), sister regions Reinforce at half strength, always Hold. Guess-free by design.

### 3.4 Sieges, Pillage, landings

- **Walls:** Fort 2, City 2, Capital 3, Fortress City 3, Old Castle 2, Ancient Wall 4. Ambara +1.
- **Invest:** at the War beat, +1 progress, +1 per Breach or Sapper unit (max +3), +1 for a Monitor in the adjacent sea. The garrison loses 1 hp per unit per round unless a friendly fleet holds an adjacent sea after Movement. Progress = Walls breaches them.
- **Relief:** a relief army attacks the investing army, which fights as Hold without works; the garrison joins the relief side automatically.
- **Storm:** Assault vs Hold with Walls cover; Guards +1 edge.
- **Pillage:** after battles. It **becomes a battle** (raider attacks with Flank) if any enemy army stood in or entered the target this round, or an enemy Reinforce names it. Otherwise the region is Ravaged, the raider takes its next production, the victim +1 weariness. Not the same region two rounds running.
- **Landing:** if an enemy Patrol fleet is in the landing sea at the end of tick 1, the lander's warships there fight it first; if they lose, the landing fails. Non-Marines −1 edge; a Marines-only landing counts as Flank. 1 Transport per 4 units.

### 3.5 Navy

Sea battles have no posture guess: guns × hull. Fleets move by the tick rules. Missions persist:

- **Patrol:** removes the pirate penalty in this and adjacent seas; intercepts landings; delays enemy voyages landing here.
- **Blockade** (at war, next to an enemy port): its routes and Port volume stop, +1 war score and +1 victim weariness per round; the only thing that cuts a colony off. Applies at the War beat if the blockader holds the sea after Movement.
- **Evade:** the fleet avoids every sea battle this round, slipping to its fallback sea; it can't Patrol, Blockade or escort.

| Ship | From | Build | Guns / hull / carry | Job |
| --- | --- | --- | --- | --- |
| Survey Sloop | 1 | 2 | 0 / 2 | Survey range, scout seas |
| Transport | 1 | 3 | 0 / 3 / 4 | Carry armies |
| Frigate | 1 | 4 | 1.0 / 3 | Escort voyages, hunt pirates; all-Frigate fleets get tick 2 |
| Ship of the Line | 1 | 8 | 2.4 / 6 | Battle line, blockade |
| Monitor | 4 | 5, 2 Mat | 2.2 / 7 | Coastal defence, +1 siege progress; home and adjacent seas |
| Ironclad | 10 | 10, 3 Mat | 3.2 / 9 | Late battle line |

### 3.6 War declaration (the ultimatum)

- A declaration is a Plan order, revealed at Reveal. It **takes effect at the War beat. Armies may cross from the next round.** The target gets one full Plan, knowing it, to muster, Reinforce, set postures, call its ally or offer terms. It still doesn't know where the blow lands.
- Declaring is allowed from round 3. Neutrals need no ultimatum.
- **Casus belli:** Claim, Grievance (relations ≤2, an Exposed operation or Sweep catch, an unprovoked attack), Liberation (your Patron city-state or former land), Ally's call, **Balance** (Censure, §6.8). The war plan's first war counts as having one.
- **No casus belli:** every nation gets a Grievance against you for 6 rounds; −2 Renown.
- **Mutual declaration** in one Plan makes one war; each side needs its own casus belli. Neither is unprovoked: no Grievance, no victim relief, both count as having declared.
- Routes between belligerents pay nothing in any Ledger where they are at war.

### 3.7 Alliances

- **Defensive Alliance:** relations 8+, max 1 (Albis 2), 1 Gold per round each. Formed by matched offers or offer + accept.
- When a nation declares on you, your ally's call arrives as a dispatch in the Plan before the first crossing (default Join). **Joining counts as declared on the original date,** so the ally can strike in the first crossing round. Only a defender's ally is called.
- Allied armies may enter each other's land and fight as one side.
- Declining ends the alliance: −3 relations, −2 Renown. It also ends at a Diet where the allies are first and second in Standing.

### 3.8 Occupation and peace

- **Occupation, not annexation.** A region taken from a nation is *occupied*: Ravaged for both sides, +1 war score per round to the occupier (max 3; capital 3). It skips the loyalty ladder and can't defect.
- It **reverts** at the War beat if no occupying army is in it or adjacent. For the owner that counts as Liberation.
- Land changes hands between nations **only through Cede.** A ceded region arrives Restless with no Lean. Occupying a capital seizes one relic (dispatch).
- **Peace:** after round 2 of a war, the side ahead may offer terms costing up to its snapshot war-score lead; white peace any time. Plan N offer → Plan N+1 answer → effect at step 0. Matched white peace in one Plan takes effect that round. An offer is void if a region it cedes is no longer occupied. At weariness 10 an affordable offer is auto-accepted ("Forced").

| Term | War score |
| --- | --- |
| Cede an occupied region | 4 (capital 8) |
| Reparations: 6 Gold over 3 rounds | 3 |
| Honours: +2 Conquest (max 2 per game; none in round 18) | 4 |
| Disarm: 2 border units disband, no forts there 4 rounds | 3 |
| Release a city-state the loser is Patron of | 2 |

- **War score:** battle won +2 (+1 decisive); each region occupied +1/round; blockaded port +1/round; siege round or pillage +1; surrender +2.
- **Weariness (0–10)** at the War beat: +1 per round at war, per battle lost, per own region occupied, per round the front is short, per enemy pillage; −1 per round at peace. Unprovoked victim skips the per-round +1 for 3 rounds. At 4: −1 Works/round. At 7: lowest-Support estate −1. At 10: forced acceptance.
- **Two-front relief:** at war with 2+ nations, skip the per-round +1 and gain 1 free Militia a round at your capital.
- **Last Bastion:** with 4 or fewer regions, +2 Walls at your capital; no term may leave you below 3 regions.
- **War measures** arrive as dispatches at weariness 3, 6 and 9 (cards 32–38). War plan perk: −1 Works on every muster.

### 3.9 Roster

| Unit | From | Build | Power | Keyword | Role in the guess |
| --- | --- | --- | --- | --- | --- |
| Militia | 1 | 1 | 1 | Home Guard: +2 morale on own land, −2 off; no upkeep at home | Cheap planned defence |
| Line Infantry | 1 | 3 | 3 | — | Holds anywhere |
| Light Infantry | 1 | 3 | 3 | Rough-trained | Enables Flank |
| Light Cavalry | 1 | 3 | 3 | Scout, Raider; all-cavalry tick 2 | Reads postures, Flank, Pillage |
| Field Artillery | 1 | 4, 1 Mat | 4 | Guns (half fire short of Materiel), Breach | Punishes Hold and Walls |
| Marines | 1, coastal | 4 | 4 | Marine, Colonial | Crosses water; Marines-only landing = Flank |
| Guards | 4 | 5 | 5 | Anchor, +1 edge storming | Wins storms |
| Heavy Cavalry | 4 | 5 | 5 | Shock: double terrain effect | Enables Flank; wins meetings in the open |
| Engineers | 4 | 3, 1 Mat | 2 | Sapper: river, +1 siege, works to 3 | Cracks forts |
| Battle Mages | allied circle | 3 + 1 mage | 4 | Arcane: ignore cover and works, double vs Horrors, +1 strain per battle (both sides' mages count) | Punishes Hold |
| Landship | 10 | 9, 3 Mat | 9 | Engine, Heavy; no marsh, jungle, mountains | Breaks a modern line |

- **Muster affinity** (−1 Works, no distance surcharge) and the region tags are as v1.
- **Mercenaries:** any non-engine unit at 2× its Works cost in Gold, hired at Home, fights this round, can't move; paid at Ledger; deserts when the front is 50%+ short of Gold. A Militarist city-state's Patron hires at 1.5×, no desertion.
- Generic units may interact with postures. Nation powers may not (§9.1).

## 4. Economy

### 4.1 Goods and production

- **Goods:** Grain (base 2, range 1–5), Materiel (3, 1–7), Luxuries (4, 2–9). Gold capped at 25, applied once at the end of Ledger.
- **Region card faces:** **Work** + (level + 1) Works this round. **Harvest** + (level + 1) of the region's good (Specialties only on the \~8 regions without a good). **Trade:** open a route, **Ship** (add level + 2 to this round's sell order, outside the cap, at the clearing price), or **Invest** in a concession.
- **Industry** replaces land-scaled passive Works: +1 Works per tier-3 region, +1 per City, +1 per Industrial region at tier 2+. Regions taken in the last 3 rounds give none. Known at the start of Plan.
- **Admin:** 1 Gold per 2 regions beyond 6, −1 per City; land taken within 4 rounds counts double. A standing toggle pays admin in Luxuries (1 Lux = 2 Gold).
- **Leftover Works → Gold 3:1** at Ledger (after Claims), including Works committed to claims you didn't receive.
- **Warehouse:** one shared, 12 + 2 per Port + Laws and enhancements. Overflow is dumped at half the clearing price and shows as **Glut** on next round's market strip, counting as sold in next round's net.
- Enhancement play costs as v1.

### 4.2 Market clearing

- In Plan you enter **quantities only:** buy N or sell N of a good, never both, no price conditions. **Standing orders persist;** the default is "sell surplus above a reserve of 2 per good".
- At step 5: **net** = units sold − units bought, all seats plus last round's Glut. **Depth = number of seats.** The price moves *before* anyone trades:

| Net this round | Clearing price |
| --- | --- |
| net sold ≥ 2 × depth | shown − 2 |
| net sold ≥ depth | shown − 1 |
| within ± depth | shown; then it steps 1 toward base for next round |
| net bought ≥ depth | shown + 1 |
| net bought ≥ 2 × depth | shown + 2 |

- Everyone trades at that one price. Sellers get P; buyers pay **P + 1**. The world market fills every order.
- **Funding:** you may queue only buys you can pay at shown + 1. If the price rises, the extra comes from treasury at Ledger, into debt if needed.
- **Volume cap** (buy + sell) = 2 + 1 per route + 1 per Port (Columbra +1 per rail, max +3), max 8. Ship, Trade Fair and Speculation trade outside the cap but at the clearing price.
- Seller bonuses (Kesselmark, Protection) are paid on top of the clearing price; they don't move it.
- The Ledger preview shows the range P−2…P+2. The reveal shows one strip per good: each nation's order as a bar, net against depth marks, the arrow.

### 4.3 Routes

- **Slots:** 2 + 1 per Port (max +2) + at most 2 bonus (Merchants Minister, Mercantile Patron, Charter); cap 6 (Zanjar 7).
- **Neutral berths:** city-state 1 (+1 reserved for its Patron), neutral kingdom 2, great-power core 3 (from round 10). Opening a route to a neutral is a **sealed bid** at step 2d: Route Claim = Gold offered (min 2) + 1 if relations 6+ + 2 if Patron. Highest Claims take free berths; then the ladder. Winners pay; losers are fully refunded and the order fails (card returns). A held berth stays held until war with that polity or Embargo; nobody can outbid a holder.
- **Route to a rival nation:** no berth, no consent. Opener gets 2 Gold + 1 of the partner's good per round; partner gets 1 Gold + 1 of the opener's good, and relations +1 per round.
- **Route to a neutral:** 1 Gold + 1 of its good per round.
- **Income at Ledger.** A route pays nothing if its ends are at war, a Blockade covers its port, or its path crosses a region held by a nation at war with either end. Each pirate-held sea on the path (snapshot) is −1 Gold (Patrol and Morwen's ports cancel it).

### 4.4 Embargo

- A free order, once per round, resolved at step 2a. It **beats a route between the same pair opened the same round.**
- It breaks every route between you and the target; neither side may open one for 3 rounds. The target's routes may not path through your land or home seas; they reroute or break.
- No repeat on the same nation for 6 rounds. Not an act of war. Locked Commerce points are unaffected.

### 4.5 Concessions

Pay 3 Gold at a foreign region on a route or next to you: 1 of its good per round; the owner gets 2 Gold once and +1 relation. No limit per region, so no contest. Frozen while at war with the owner.

### 4.6 Building and wonders

| Build | Works | Goods |
| --- | --- | --- |
| Tier 2 | 4 | 1 Grain |
| Tier 3 | 7 | 2 Materiel; access to all three goods |
| City | 8 | 2 Luxuries + 2 Materiel |
| Fort, Rail | 3 | 1 Materiel |
| Port | 3 | — |

- Builds use this round's Works and stock at the start of Home and cannot fail.
- **Wonders:** cost = (v1 points − 2) Works + 5 of its material + 2 of a second good (Cloud Dreadnought: 14 Works, 5 Materiel, 2 Luxuries). Funded each round by **Commission** at Home: Works, goods from stock, Gold at 3 per Works. Progress is public; this round's funding is hidden.
- **Same-round completion** (step 2d): higher overpaid Commission wins, then the ladder. Losers get 40% of what they committed back as the wonder's material goods (excess over the warehouse as Gold).
- Completion: 3 Grandeur VP (a nation's 3rd and later wonders score 1), +2 Renown.

### 4.7 Debt

- **Overdraft:** if Ledger would take Gold below 0, take one **Debt Due** per 3 Gold short (rounded up). Debt Due stays in hand, resolves for 3 Gold, and is −1 VP if held at the end. No voluntary loans (War Bonds is one).

## 5. Growth and the map

### 5.1 Claims and the split rule

All land-taking resolves at step 2b: Settle, Land Grant, voyage landings, Surveys.

**Ask.** A Settle asks for 2 territories of a wild region (Zaporova 3). A voyage landing asks for the whole region.

**Split.** A region has T free territories. If the asks fit, all are filled. Otherwise each claimant gets floor(T ÷ claimants), up to its ask. Leftover territories go one at a time to the highest claim strength, then the ladder. **You pay only for what you receive;** unused Works become leftover Works. Getting nothing is a failed order.

**Claim strength** (closed list, read from the snapshot; cost never enters it):

| Source | Strength | Visible? |
| --- | --- | --- |
| Your land is adjacent | +1 | yes |
| Your Chart on the region | +1 | yes |
| Your army stood there at round start (Escort) | +1 | yes |
| Explore plan, far-shore land | +1 | yes |
| Columbra, next to its rail | +1 | yes |
| Qolla, hill or mountain land | +1 | yes |
| Land Grant card | +1 | no |

- **Settle cost:** 2 + 0.3 × land Works, halved under territories, plus terrain surcharge (plains, steppe, towns +0; forest, hills +1; marsh, jungle, mountains +2). Paid from this round's Works; a Settle funded by this round's Work is legal because Home runs first.
- **Escort:** an army in a wild region lets you Settle there even if not adjacent, −1 Works; the land starts Restless.
- **Homestead tokens:** end a Ledger with a Grain surplus of 3+ (2 with Cooperatives) to gain one (hold 2). A token pays 2 Works of a Settle. Short claims give no token.

### 5.2 Tiers and shared regions

| Holding | Works at | Tier cap |
| --- | --- | --- |
| Minority (less than half the territories) | level 0 | 0 |
| Majority | its tier | 2 |
| Whole region | its tier, +1 Harvest | 3 |

- A minority holding's Lean is the majority holder at Influence 1, giving that holder a standing +1 push there each Influence step. A split frontier becomes a slow squeeze, not a deadlock. No buy-out rule.
- A circle belongs to the majority holder. Terrain caps stay (marsh tier 1 until the Drainage Act). A tier built at Home stays if the region is occupied the same round.

### 5.3 Voyages

- **Launch** is a Home order: 3 + 0.5 per leg Gold, 3 Works, 1 Grain; arrives in 1 + legs ÷ 3 rounds. 1 voyage in flight (explore plan 2).
- **Public intent:** in-flight voyages show the target coast and arrival round, not the region.
- **Landing** at step 2b of the arrival round, under the split rule. In 2c it also takes one free neighbour if nobody claimed it. If it got nothing, it lands on the best free region on the same coast (previewed). If the whole coast is taken, Gold is refunded and the card returns.
- **No random loss.** A voyage whose route crosses a pirate fleet of 3+ or an enemy Blockade, or whose landing sea holds an enemy Patrol (at war), arrives one round later. A Frigate escort cancels pirate and Blockade delays. Voyages never fight.
- **Landfall** (first landing on a coast): +1 Renown and a free Near find. Shared by all who land in the same round. No VP.
- **Overseas** as v1: colonies produce in full, 1 Gold per cluster, only Blockade cuts them off, unpaid upkeep makes them Restless, a 3+ cluster gets colonial Militia (1 per 4 rounds, max 2).

### 5.4 Surveys, Charts, Delve

- **Survey** (Reach face, 1 Energy, 2 Gold) targets an unowned region or marker within 2 of your land, or within 1 of your Survey Sloop or army. At step 2b: place your **Chart** (−1 Works to settle there, +1 claim strength, permanent), reveal the marker, and get a find dispatch (1 of 2) next Plan.
- **Shared site:** every surveyor gets its Chart and its own pick. A unique item (relic, hidden circle) goes to the highest claim strength, then the ladder; others draw a replacement Near find.
- **Delve** at the Hole: Home order, 2 Gold + 2 strain, 1 of 2 Dark finds. Only one nation can reach it.
- `colony_encounter` is cut. A **Colony Lead** find names a far region: your Chart goes there and a voyage to it costs 2 Gold less.

### 5.5 Great-power sheds

- In rounds 10, 12 and 14, the great powers shed ceil(seats ÷ 2) provinces, farthest from their capitals first. They become wild land with a Ruin marker (free Survey; coastal ones are voyage targets).
- Each shed is shown on the map one round ahead. From round 10 the remaining cores can be attacked under neutral-kingdom rules and offer 3 berths.
- Shed land counts **half** for Dominion.

### 5.6 Neutral land

- Neutral garrisons and the co-attack rule are in §3.2. A neutral region whose garrison falls is owned at once by the winning side; Cede applies only between nations.
- Attacking a city-state or neutral kingdom: every nation with relations 6+ toward it loses 2 relations with you, and its Patron gains Liberation for 6 rounds.
- Sway, Patrons and annexing are in §6.7.

### 5.7 Pirates

- **Intent arrows:** pirates move at Seas by a published rule (toward the adjacent sea with the most route Gold). The snapshot shows each fleet's next move, so Patrol is a read.
- A pirate fleet entering a sea with a Patrol fleet fights it. Sinking one: +1 Renown and 2 Gold.
- **Havens:** one per 2 seats. Taken by landing against 3 Line; everyone who takes part gets +2 Renown; spawns end and the island becomes wild land.
- Pirates delay voyages (§5.3) and skim routes (§4.3). They never sink voyages at random.

### 5.8 World generation targets

| Target | 4 seats | 6 seats | 8 seats |
| --- | --- | --- | --- |
| Regions (\~26 per seat) | 105–110 | 155 | 205–210 |
| Wild home regions per seat | 13 | 13 | 13 |
| Far coasts (1 per seat, 4–6 regions) | 4 | 6 | 8 |
| Far regions per seat | 6 | 6 | 6 |
| Great powers × regions | 2 × 7 | 3 × 7 | 3 × 8 |
| Pirate havens | 2 | 3 | 4 |
| City-state + kingdom within 3 of each capital | 1 + 1 | 1 + 1 | 1 + 1 |

- **Home ring:** each capital has ≥3 wild regions within 2 that are 2+ steps closer to it than to any rival capital, and ≥2 within 2 that a neighbour can also reach.
- **Fair races:** each coast's nearest launch point is 3–5 legs from at least two capitals; Landfall in rounds 3–6.
- Wild home land runs out around round 8; sheds refill the frontier in rounds 10–15.

## 6. Society, scoring and the Diet

### 6.1 VP budget (4 seats, per nation)

| Source | Avg VP | Notes |
| --- | --- | --- |
| Conquest Ledger | 2.9 | Cede-only |
| Commerce Ledger | 3.6 | Locks after 3 Ledgers; cap 7 |
| Grandeur Ledger | 4.6 | Live; 3rd wonder scores 1 |
| Discovery Ledger | 4.1 | Coast Primacy replaces Landfall |
| Ambition | 2.5 | +1 at 3, +2 at 6 on your plan's Ledger |
| Realm | 3.7 | Dominion (shed land half) + Patrons |
| Petitions | 3.5 | Public |
| Awards | 4 | 4 public, \[3,1\] |
| Intelligence | 0.75 | Shared firsts |
| Debts | −0.5 | Overdraft adds some |
| **Total** | **≈29.1 per nation, ≈116 per table** | Target 112–118 |

Expected plan totals: war ≈27.5, explore ≈30.5, trade ≈29, build ≈29. Triggers: explore >1.10× → Primacy +1; war <0.9× → Conquest cap 8 (or Cede 3 war score).

**Locked vs at-risk bars.** Locked (solid): Honours, Rifts closed, petitions met, Intelligence, Ambition, locked Commerce. At-risk (hatched): ceded land in its hold window and held, unlocked routes, Grandeur, relics, landmarks, Coast Primacy, Patrons, Dominion, award leads. Rivals plan against the hatched bars.

### 6.2 The Ledgers

- **Conquest:** +2 per region ceded to you by a peace term and held 3 full rounds after cession (cap = 24 ÷ seats VP, rounded up: 6 at 4 seats); +2 per Honours term (max 2 per game); +1 per Rift closed outside your own land. Occupations score nothing. Cessions after round 15 can't meet the hold.
- **Commerce:** a route held 3 straight Ledgers locks its point (+1 neutral, +2 rival nation; max 3 neutral partners). Each partner locks once per game. +1 per concession held 4+ rounds (max 2). Cap 7. Embargo and war stop future locking, not locked points.
- **Grandeur** (was Works): +1 per tier-3 region and +1 per City (cap 8), +1 per 3 enhancements (cap 3), 3 per wonder (3rd+ score 1). Scored live at the end.
- **Discovery:** **Coast Primacy** +2 per named coast where you own the most regions (at least 2) at game end; occupied regions count for nobody; ties by ladder step 2 on round-18 Standing. 2 per relic held at the end, 1 per landmark held, 3 for opening the Door.

### 6.3 Other sources

- **Ambition:** your plan's Ledger pays +1 at 3 points and +2 more at 6.
- **Realm:** Dominion 8/11/14/18/22 regions; +1 per city-state you are Patron of (max 2).
- **Petitions:** 1 VP each, +1 if that estate holds your Minister seat.
- **Awards:** 4 public, one per family, 3/1 at 4 seats (4/2/1 at 5–6; 4/2/1/1 at 7–8), live leader marker; ties split.
- **Intelligence:** 1 VP for your first success of each operation type, max 2 (subvert 5); shared if simultaneous.
- **Debts:** −1 per Debt Due or Fey Debt held at the end.

### 6.4 Standing and the reveal

- **Standing** = projected VP at round start, frozen for the round, shown in the snapshot. It drives the tie ladder, the Concert and the HUD.
- Each Standing chip ticks step by step with a VP delta and a one-line cause ("−2 Commerce: Embargo by Kessia").

### 6.5 End game

- Round 18: dispatches lapse; no Honours term can be won; cessions in rounds 16–18 only deny.
- **Final Session** order: petitions from Diet 15, Debts, Awards, Ledgers and Realm, then the ranking. No Audience, Laws, Minister or Concert.
- **Final ties:** higher Renown, then lower round-18 Standing.
- Last-round guessing is symmetric: everything is set in Plan; nobody has a last word.

### 6.6 The Diet

Rounds 3, 6, 9, 12, 15, a 90 s screen after Upkeep. Agendas, Laws and Disaffection resolve automatically first (as v1). Every pick is secret; all reveal together. Only the Concert vote touches other nations, so there are no contests.

**Picks:**

- **Champion** one of the 2 estates that come forward (both for 2 Renown): take its Gift (2 Commons + its Rare, or "Upgrade 1" while the Rare is locked below Support 5) or Retire one Court card; take its Petition.
- **Minister** (from Diet 6): appoint an estate at Support 5 (4 with Early Minister, 2 Renown). One seat (second seat with 4 Cities, Full game).
- **Caretaker** (from Diet 9): a nation with no Minister may name its highest-Support estate Caretaker: 4th Energy, no Minister power.
- **Queued choices** (Feudal Levy upkeep, Complaints) and **circle renewal**.
- **Concert vote** (§6.8).

**Rules:**

- **Petitions and Support are public.** Rivals can deny "win a battle". Petitions are checked on the end-of-Resolve state.
- **Delivery petitions** take goods at Home; the validator blocks selling the same goods.
- Clergy's "start no war" reads **"declare no war"**. Nobility's "gain 2 regions" counts Settle, Cede and annexation.
- Estates, Support, Wishes/Grievances, Ministers, Laws and Issues are as v1. Novgara: 3 come forward and it may champion 2. Coronation: one extra estate comes forward.
- **Layers:** Standard game uses Censure only; Laws and the second Minister seat are Full game.

### 6.7 Grip, Lean and Sway

- **Loyalty ladder** as v1: Loyal → Restless → Unrest → defect or riot. Strain and relief move a region one step at the Realm beat.
- **Grip** = 1, +2 if an army is present after Movement, +1 if next to the capital. **Pull** = the Lean nation's Influence + 1. A region in Unrest **defects if Pull > Grip**, else riots (loses a tier, resets to Restless). Unrest regions are Ravaged. A region that changed hands this round can't defect; at most once per 6 rounds.
- **Foreign-region tug-of-war (step 3b).** Each region has one Lean and Influence 0–3.
  1. Sum each nation's pushes: Sway +1 (+2 with 2 Gold), Envoys, successful Incite, standing pushes (minority holdings, Vellaine). The owner's Calm cards and rites push for "no Lean".
  2. Top pusher's **net** = its total − the second-highest total.
  3. If the top pusher is the current Lean, Influence rises by the net (max 3); otherwise it falls by the net.
  4. Below 0, the Lean flips to the top pusher with the remainder. If the owner wins, the Lean is cleared.
  5. Ties change nothing.
- **Neutrals:** Sway gives you +1 relations (+2 with 2 Gold) and the current Patron −1. **Patron** = highest relations, at least 6, after step 3b; incumbent holds ties. Benefits as v1 (Mercantile slot, Militarist mercenaries, Cultural push).
- **Annex** (from round 4): legal only if you were Patron at relations 8+ for 3 straight round starts **and** are still Patron after this round's step 3b. Cost 3 + 2 per region Gold (kingdoms double). Rivals block by Swaying the same round. An army ordered against a neutral annexed this round stops at the border; its order fails and is refunded.

### 6.8 The Concert of Powers

- At Diets 6, 9, 12 and 15, if the Standing leader leads second by 5+, the Concert votes **Censure** on the leader.
- Each nation secretly votes Aye, Nay or Abstain. Weight = 1 + Renown spent (0–3), spent whether or not it passes. The leader always votes Nay. Passes if Aye > Nay; ties fail.
- **Censure, until the next Diet:** every nation holds a **Balance** casus belli against the leader (no Grievance; can't cede the leader's capital; a war declared under Balance keeps it after Censure ends), and operations against the leader are difficulty −1.
- Motions are deferred to an expansion.

### 6.9 Energy

- 3 Energy. **4th Energy** from your first Minister (Diet 6) or a Caretaker (Diet 9). Cap 4; Folded Hour and the Iron Crown can make it 5 once.

### 6.10 Renown

Cap 10. Earn: battle won vs a nation +1 (max 1/round), pirate fleet sunk +1, Rift closed +2 (contributor +1), wonder +2, Landfall +1, becoming Patron +1, Honours +1, haven +2. Lose: no casus belli −2, declining an ally −2, Exposed −1, losing your capital −3. Spend: champion both 2, Early Minister 2, Concert votes 1–3, Summit (+2 relations with a rival, once a round) 2, Rally (−2 weariness, once per war) 2, Scandal 3. Target 9–13 earned per nation.

## 7. Arcane and intrigue

### 7.1 Intel levels

| Layer | What you see at each Plan start |
| --- | --- |
| **Public** | Everything in §2.7; the number of foreign agents in your realm (not whose) |
| **Network** (1+ agent in a rival) | Their mages, Rite cards in hand, home-spy count, true strengths under Sealed Orders |
| **Dossier** (3 rounds; 5 on a Great) | Network, plus their full hand (Retained included), standing postures, works and Watch posts, as of each snapshot. Never their committed plan. Silent: the target isn't told |

No information gives combat edge.

### 7.2 Spies and networks

- Every nation starts with 1 spy at home. **Recruit** 3 Gold (max 2 a round, 6 spies total; Vantaro 7) at Home.
- **Infiltrate** (Covert face, 1 Energy, Home): +1 agent in a rival's network (max 3 per rival). No roll. New agents can't operate until next round.
- Home spies are posted in Plan as **Watchers**, free, like postures, on the Court or one region. Unposted spies stand on the Court.

### 7.3 Operations

> **Pressure** = 1 + 2 per agent you have in that nation. Margin = Pressure − (Security + difficulty). 1+ is Success, 4+ is Great, −2 to 0 is Nothing, −3 or worse is **Exposed**.

- **In Plan** play an Operation (Covert face of any Land card, 1 Energy): type, rival, target (the Court for Steal and Dossier; a region for Incite and Sabotage). Max one operation per rival per round. Ops open in round 4. They resolve at step 3a.

| Security at target | Value |
| --- | --- |
| Court | 3 |
| Region | 1; +1 army there at snapshot; +1 Fort; +2 City or capital |
| Each Watcher posted there | +2 |
| Black Chamber / Secret Police (Court) | +3 / +2 |

| Op | Difficulty | Success | Great |
| --- | --- | --- | --- |
| Dossier | 0 | Dossier 3 rounds | 5 rounds |
| Steal | 1 | 2 Gold or 2 goods (chosen in Plan) | The relic named in Plan; if gone, double |
| Incite | 1 | +1 push and Lean to you (joins step 3b) | +2 |
| Sabotage | 2 | Region Ravaged; at war +1 weariness instead | Both |

- **Exposed:** lose 1 agent (all at −6), −1 Renown, you are named, the victim gains a Grievance against you.
- **Several attackers** on one target each resolve against the same Security. If thieves want more than exists, they split evenly, remainder by the ladder; nothing in stock means the op fails. Two Greats on one relic: higher margin takes it, then the ladder; the loser takes double Gold.
- Steal takes from stock after Home and escrow. A relic invoked at Home can't be stolen.
- Censure: −1 difficulty against the leader.

### 7.4 Counter-intelligence

- **Sweep** (Covert face at home, 1 Energy, Home step, before operations): each foreign network in your realm loses 1 agent (Secret Police 2). Expelled agents go home. You learn each network's owner and size and gain a Grievance against them.
- **Black Chamber** (1 Energy, Retain): Court Security +3 this round and next; an operation against you that comes out Nothing is Exposed instead. The first round is hidden defence, the second public deterrence.
- Watch posts persist, so a defender who never touches them is read by a Dossier.

### 7.5 Veil, Rifts and Horrors

- **Strain** comes from rites (1), overchannel (+2), arcane enhancements without a mage (1), each Battle Mage fight (1 per side's mages), Delve (2), the Door (2).
- **Counted only at the Realm beat:** all strain added and removed is summed; every region at **4+ tears** into a Rift; then every region loses 1. The Veil lens forecasts ("3 → tears if anything adds 1"). Owners can Ward the same round.
- A Rift makes its region Ravaged and in Unrest and spawns a **Horror:** strength 3, +1 a round, max 6. It strikes every second round.
- **Telegraphed target:** at the Realm beat before a strike, the map shows the adjacent region with the lowest defence strength (ties hit the higher Standing). Defenders get a full Plan to garrison. The Horror moves in tick 1 and fights. **Horrors are guess-free:** they Hold in their Rift and Assault when they strike.
- **Entering a Rift:** any army may enter a foreign Rift region from an adjacent region without war. It is the only crossing without notice. The round after the Horror dies, entrants get a forced move home (shown).
- **Closing:** nations not at war that enter a Rift fight the Horror as one side. The closer is the side with the most surviving power (ladder from step 2; a stand-off closes it with no credit). Closer: +2 Renown, +1 Conquest (not in own land), counts as a battle won. Other contributors +1 Renown. Nations at war in a Rift use the melee rule. Closing your own Rift gives Renown only.
- Drowned Bell and the Clerics' overchannel close a Rift at Home; armies that marched in find it empty, and their move still happens.
- **Wards:** Runecarvers, Clerics, the Ancient Wall, Synod Wardens, Sanctuary.

### 7.6 Circles and rites

- Circle "?" markers are visible from setup. You court only circles in your own land (majority holder): 1 Energy + demand; allied at favour 2, max 3. Renewal is a secret Diet pick. Mages refill each round.
- Each allied circle puts one Rite card in your Court deck. Cast: 1 Energy + 2 mages + 1 strain where the circle stands; overchannel +1 mage, +2 strain. Targets read the snapshot; a vanished target fails the rite (mages refunded, Energy spent).

| Circle | Rite | Overchannel | Step |
| --- | --- | --- | --- |
| Sorcerer's Tower | An army +1 edge in its battles this round | +2 edge, enemy −1 morale | 4 |
| Runecarvers | Ward: a region −3 strain, can't tear for 2 rounds | Whole holding | 1 |
| Siege Trigonomancers | Sap the Walls: +2 siege progress | Fort destroyed if you take the region this round | 4 |
| Necromancers | 2 Militia here, no Grain upkeep | 3 Militia; region turns Restless | 1 |
| Druid Circle | Bounty: +3 Grain | Also Ravage an adjacent enemy region | 1 / 3a |
| Fey Grove | Calm 2 | **Fey Mist:** a named enemy army in or next to your land can't move this round; its moves fail and are refunded | 1 / 3a |
| Storm-Callers | Fair Wind: a fleet gets tick 2, or +2 market volume | **Tempest:** a named sea blocks enemy movement and Blockade this round | 4 |
| Shamanic Council | Reveal every circle and find within 2 | A free Survey | 1 / 2 |
| Hedge-Wizards | +3 Works | +5 Works | 1 |
| Alchemists | Convert 2 of one good to 2 of another | 3 into 3 | 1 |
| Syndicate | +2 volume, ignoring blockade and pirates | Also +1 of your scarcest good | 5 |
| Sisterhood | A Dossier on one rival | On every rival | 3a |
| Mind Takers | Place 1 agent in a rival network; it doesn't show on their count and survives the next Sweep | 2 agents | 3a |
| Clerics' Order | −4 strain anywhere (3a if abroad), or resolve 1 issue | Close a Rift of strength ≤3 | 1 |
| Wizard University | Prepare 2 | Prepare 2, draw 1 | D |

### 7.7 Relics and finds

- Finds are face-up picks delivered as dispatches (contents as v1, plus Colony Lead). You may always skip.
- **Relics** sit in the face-up Reliquary. Invoke at Home for 0 Energy (Saint's Finger: remove all issues; Iron Crown: +1 Energy at Desk and Calm 2; Drowned Bell: close a Rift; Star Chart: a free voyage); that protects it from a same-round Steal. Held at the end: 2 Discovery.
- **Landmarks** and the Geometric Door as v1.

## 8. Cards

### 8.1 Decks and refill

- **Land deck** (region cards) and **Court deck** (Decrees, Measures, Signature, Rites, Issues).
- **Refill at the start of Plan:** up to **3 Land + 2 Court** (Land 4 from 12 regions; Hanlin +1 Court). Retained cards count toward their deck's number; Issues take no slot. Each deck has its own seat RNG stream.
- **Retain** cards stay automatically (discard free in Plan). The capital card has Retain and a **Govern** face (1 Energy: enact or repeal a Law); Cities have Govern too.
- **At Upkeep** discard everything not Retained; unresolved Issues Bite. Debt Due, Fey Debt and Nationalist Surge stay in hand.
- **Starting Court deck:** Signature, Administration ×2, Muster the Reserves. Court floor 5.
- **Offers** are face up: take one card (to the discard) or **Retire** one Court card (max 1 per Diet span; not Signature or Issues). Sources: Diet Gifts, War Measures, finds, Rites.
- **Upgrades** ("+", once per card): the Diet's locked-Rare slot, each City founded, Polytechnic. Expect 1–3 per nation.

### 8.2 Energy

A region card costs 1 (+1 if Restless or worse). Decrees cost 0–2. Army orders (Attack, Storm, Invest, Pillage, Land) draw on the same Energy, which is Plan's main tension. Five zero-cost cards, each with a printed price.

### 8.3 Keywords and card text

- Two keywords: **Retain** and **Exhaust**. Six types: Land, Decree, Measure, Signature, Rite, Issue.
- A **step glyph** (D, 1–5) sits under the Energy gem and orders the reveal ticker.
- **Card-text test:** a card may say "if X" only when X is known at Ready (snapshot or own plan), or X changes what you *gain*, never what you *do*. Nothing reads a rival's plan.

### 8.4 Step per card family

| Family | Step |
| --- | --- |
| Draw, prepare, +Energy | D |
| Works, Gold, Calm (also pushes in 3b), musters, builds, Laws, issues, Security, Sweep, voyage launch, own-land rites, relic invokes | 1 |
| Settle, Land Grant, Survey, Charter, landings on arrival | 2 |
| Sway, Envoys, operations, hostile rites | 3 |
| Movement, battle modifiers, Tempest | 4 |
| Market cards | 5 |
| Issue Bite, weariness | Upkeep |
| Signatures | By effect |

### 8.5 The card list

Collide: **—** can't collide; **Yes** enters a contest it can lose; **Mod** changes a contest but can't lose; **Agg** aggregate.

| # | Card | Pool | E | Effect | Upgrade | Step | Collide |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | Administration | S | 1 | +2 Works or Calm 1 | +3 / Calm 2 | 1 | — |
| 2 | Muster the Reserves | S | 1 | 1 Militia in an own region; 2 if at war or under a pending declaration (snapshot) | Cost 0 | 1 | — |
| 3 | Drill | Army C | 1 | An army +1 edge this round; if it Holds without moving, this round's works cost no Gold | +1 morale | 1/4 | Mod |
| 4 | Forced March | Army C | 1 | An army moves in tick 2 and may attack there; +1 weariness | No weariness | 4 | Yes |
| 5 | Staff College | Army R | 1 | Retain. This round the approach/posture table gives no edge, cover loss or cut-off against this army | Also +1 edge | 4 | Mod |
| 6 | Land Grant | Nob C | 1 | Settle adjacent wild land at half Works, +1 claim strength (hidden); starts Restless | Starts Loyal | 2 | Yes |
| 7 | Feudal Levy | Nob C | 1 | 1 Militia per tier-2+ Rural region (max 3); disband at next Diet unless 1 Grain each | Max 4 | 1 | — |
| 8 | Hereditary Estates | Nob R | 1 | Exhaust: a Rural region permanently Harvests +1 and +1 Grip | 2 regions | 1 | — |
| 9 | Trade Fair | Merch C | 1 | Sell up to 3 goods at the clearing price, outside the cap | Up to 5 | 5 | Agg |
| 10 | Charter | Merch/Adm C | 1 | Exhaust: +1 route slot permanently; open 1 route with no Energy; to a neutral +2 Route Claim | Cost 0 | 2 | Yes |
| 11 | Speculation | Merch R | 1 | Retain. Buy up to 3 of one good with no spread, or sell 3 at +1, at the clearing price, outside the cap | Up to 5 | 5 | Agg |
| 12 | Foundry Contract | Ind C | 1 | Field Artillery or Engineers at an Industrial region, −2 Works | Materiel free | 1 | — |
| 13 | Rail Bonds | Ind C | 1 | A Rail with no Works (Materiel paid); +1 Works | 2 Rails | 1 | — |
| 14 | Mass Production | Ind R | 1 | Each Industrial region you Work this round +2 Works | Also Industrial Harvest +1 | 1 | — |
| 15 | Overtime | Work C | 0 | +3 Works; Workers Complaint (−1 at next Diet) | +4 | 1 | — |
| 16 | Union Pact | Work C | 1 | Choose at play: resolve a Strike or Bread Riots in hand free, or +3 Works | Both | 1 | — |
| 17 | Cooperatives | Work R | 1 | Exhaust: a Homestead token now; tokens need a Grain surplus of 2 | 2 tokens | 1 | — |
| 18 | Sermon | Clergy C | 1 | Resolve 1 issue in hand at no other cost | Cost 0 | 1 | — |
| 19 | Charity | Clergy C | 1 | Calm 2 own regions, 1 Grain each | Calm 3 | 1 | — |
| 20 | Sanctuary | Clergy R | 1 | Exhaust: a region permanently Warded, +1 Grip | + a neighbour | 1 | — |
| 21 | Lecture Circuit | Acad C | 1 | Draw 2 from either deck, then prepare 1 | Draw 3 | D | — |
| 22 | Expedition Grant | Acad C | 1 | Survey within 3 of your land, sloop or army, no Gold; the find offers 3 | Cost 0 | 2 | Yes (unique find) |
| 23 | Polytechnic | Acad R | 1 | Exhaust: upgrade 2 Court cards (Signature, Rites allowed), live from next draw | 3 cards | 1 | — |
| 24 | Royal Decree | Crown C | 1 | +2 Works and Calm 1 | +3 Works | 1 | — |
| 25 | Envoys | Crown C | 1 | Two Sways (+1 each, no Gold) into the push sum; either may target a polity you have a route to | +2 each | 3 | Agg |
| 26 | Coronation | Crown R | 2 | Exhaust: +3 Renown; Calm all Restless regions; one extra estate comes forward at next Diet | Cost 1 | 1 | — |
| 27 | Hydrographic Survey | Adm C | 1 | Launch a voyage at −2 Gold; it arrives 1 round sooner (min 1) | Also Surveys the landing site | 1→2 | Yes |
| 28 | Naval Estimates | Adm R | 1 | Commission a ship at −3 Works; it may take a move order this round | Materiel free | 1/4 | Yes |
| 29 | Sealed Orders | Chanc C | 1 | Rivals' next 2 snapshots show "?" for the count and type of your armies and fleets; "?" armies count as Flank-capable; Scouts, Networks, Dossiers see true values | 3 snapshots | 1 | Mod |
| 30 | Black Chamber | Chanc C | 1 | Retain. Court Security +3 this round and next; an op against you that comes out Nothing is Exposed | +5 Security | 1 | Mod |
| 31 | Secret Police | Chanc R | 1 | Sweep (each foreign network −2 agents, owners named); Calm 1; Court Security +2 this round and next | Cost 0 | 1 | Mod |
| 32 | War Bonds | Money | 0 | Exhaust: +6 Gold; gain Debt Due; +2 weariness | — | 1 | — |
| 33 | War Taxes | Money | 1 | +4 Gold; Merchants Complaint | — | 1 | — |
| 34 | Call to Arms | Men | 1 | Up to 3 Line musters this round −2 Works each; Workers Complaint | — | 1 | — |
| 35 | Levée en Masse | Men | 1 | Exhaust: 2 free Militia in a region named now, at Home this round and the next 2; +2 weariness | — | 1 | — |
| 36 | Patriotic Appeal | Will | 1 | Exhaust: −2 weariness, +1 Renown | — | 1 | — |
| 37 | Martial Law | Will | 1 | −3 weariness; Complaints from 2 estates you name | — | 1 | — |
| 38 | Total War | Will | 2 | Exhaust: no forced peace for the rest of the game; every non-Army estate −1 at each Diet | — | 1 | — |
| 39 | Lost Library | F | 0 | Exhaust: draw 3 from either deck | — | D | — |
| 40 | Old Map | F | 0 | Exhaust: launch a voyage for no Gold | — | 1→2 | Yes |
| 41 | Folded Hour | F | 0 | Exhaust: +1 Energy this Plan (may reach 5) | — | D | — |
| 42 | Living Legend | F | 1 | Retain, Exhaust: an army +2 edge this round; +1 Renown if it wins a battle | — | 4 | Mod |

Totals: 26 can't collide, 8 can lose a contest, 6 modify contests, 3 are aggregate (Trade Fair, Speculation, Envoys); Calm cards also push in 3b.

**Defence still has cards:** Staff College (insures a posture guess), Black Chamber and Secret Police (Security before ops), Sealed Orders (denies information), Muster the Reserves, Feudal Levy, Levée (blind defenders).

### 8.6 Cuts

Reaction, Standing, Armed, Now and Order keywords; Change of Orders; Informers; Dispositions; Speculation's limit order; snapshot-price trading; `recall`; every "next turn" and "next battle" wording; Prepare-1 on fizzle (replaced by the return rule).

## 9. Nations

### 9.1 Rules for all nations

1. **Posture-neutral:** no nation power or variant changes a specific posture's or approach's results. Bonuses are morale, Walls or cost. Restrictions are allowed (Samurai). Generic units are exempt.
2. **Snapshot conditions:** "at war", "at peace", "adjacent" read the round-start snapshot.
3. **No mid-resolve choices:** pre-set in Plan or a next-round dispatch.
4. **No power touches the tie ladder.** Claim bonuses are rows in the closed strength list.
5. **Powers fire visibly** at Reveal (an icon pops on the map).
6. **Signature upgrade:** both options +1 to their main number.
7. **Setup:** seats and map are shown first. Each player is dealt 2 nations (no repeats) and 2 plans and secretly keeps one of each; all reveal together. One home lordship converts to the nation's tag and one adjacent wild region to its home terrain (Ambara hills, Qolla mountains, Tarkhan/Zaporova steppe, Columbra plains); maritime nations (Morwen, Tavaru, Zanjar) get a Port in the capital. Columbra, Hanlin, Kesselmark and Tavaru get a circle marker within 2. The pillar estate starts at Support 4.
8. **Intro game** (one power each): Albis, Ambara, Kesselmark, Morwen, Tarkhan, Tavaru.

### 9.2 The 16 nations

| Nation: identity | Plans | Power A | Power B | Signature | Variant | Pillar |
| --- | --- | --- | --- | --- | --- | --- |
| **Albis:** rich in peace, dangerous to touch | trade, build | Armed Neutrality: +1 Gold each round you start at peace; 2 alliances; Reinforce may name an adjacent allied region | Free Companies: mercenaries at 1.5×, outside the army cap | +4 Gold if at peace / a free Line | Pike Companies: Line + Anchor | Merchants |
| **Ambara:** the unconquered highlands | build, war | Fastness: +1 Walls on forts and cities; armies defending in hills or mountains +1 morale | Ascetic Synod: Frontier and capital tier 3 need no Materiel | +3 Gold, Clergy +1 / resolve 1 issue, +1 Renown | Synod Wardens: Line + banish | Clergy |
| **Columbra:** rails carry the frontier | build, explore | Iron Horse: rails −1 Works; each rail +1 market volume (max +3) | Manifest Frontier: Settle next to your rail −1 Works and +1 claim strength | +3 Works and a free rail / a Settle at −2 Works | Rail Guns: Artillery + rail muster | Industrialists |
| **Hanlin:** the deepest hand, a ring of tributaries | build, explore | Mandarinate: +1 Court card at refill while Academy Support is 5+ | Tributary: Patron at relations 5; each client pays +1 Gold | Draw 2 (D) / +2 Sway | Rockets: Artillery paid in Gold, unreliable | Academy |
| **Kaisen:** samurai who modernise overnight | war, build | Bushido: +1 morale when strictly weaker than the combined enemy side | Rapid Modernisation: round-4 units from round 1, Landship from 7, first City −2 Works | A free Guards if at war / +2 Gold, +1 Renown | Samurai: Guards +1 morale; an army with Samurai can't Withdraw | Crown |
| **Kesselmark:** arsenal of the continent | build, war | Foundry Towns: Industrial regions +1 output and +1 Works | Arms Exporter: guns and engines −1 Materiel; your Materiel sells at +1 | +3 Works / a free Artillery if at war | Foundry Guns: Artillery + Breach 2 | Industrialists |
| **Morwen:** rules the waves | trade, war | Admiralty: +1 Gold per sea route; routes ignore pirates in seas next to its ports | Sea Lords: a fleet on Blockade also counts as Patrol in that sea; route Gold a blockaded enemy loses goes to Morwen | +2 Gold and a free Frigate / +4 Gold | Royal Marines: Marines + Anchor | Admiralty |
| **Novgara:** the bell decides | trade, build | Veche: 3 estates come forward at each Diet; may champion 2 | Kontor: +4 warehouse; Glut sells at full clearing price | Calm 2, +2 Gold / your two lowest estates +1 | Ushkuiniki: Light Infantry + Raider, no river penalty | Workers |
| **Pashar:** firmans, caravans, janissaries | trade, war | Porte: once a round, a Sway's +2 needs no Gold | Caravanserai: +1 Gold per round on every route Pashar is part of | Sway +2, +1 Renown / a free Janissaries | Janissaries: Guards from round 1, +0.3 fire; desert if unpaid | Chancery |
| **Qolla:** the silver mountain | build, explore | Silver Veins: +1 Gold per tier-2+ hill or mountain region (max 3) | Royal Road: no terrain surcharge on Settle; +1 claim strength on hill and mountain land | +4 Gold / +2 Gold, +2 Works | Silver Guard: Guards from round 1, upkeep in Luxuries | Workers |
| **Tarkhan:** strike, loot, ride on | war, explore | Steppe Raiders: all-cavalry armies Pillage for 0 Energy and take double production (loot type set in Plan; 1 per army per round) | Yam Relay: Surveys −2 Gold, range 2 from an army | A free Light Cavalry / +1 Renown, +2 Gold | Horse Archers: Light Cavalry + Skirmish | Army |
| **Tavaru:** the far coasts are theirs | explore, trade | Wayfinding: voyages arrive 1 round sooner (min 1) and cost 1 less Gold | Mana: courting a circle needs no demand | A free Survey / draw 1, prepare 1 (D) | Star Canoes: a Sloop that carries 2 units | Admiralty |
| **Vantaro:** bankers and spies | trade, explore | Banca: at Ledger, 1 Gold interest per 6 held (max 3), before the cap; Gold cap +10 | Council of Ten: +1 Pressure on operations against route partners; 7 spies total | +2 Gold, +1 per route / a free Infiltrate | Condottieri: Guards hired with Gold, never desert | Merchants |
| **Vellaine:** the court everyone envies | build, trade | Grand Cru: Luxury delivery petitions need half | Salon: +1 Renown in a round when a route partner receives your Luxuries (max 1); a standing +1 push on neighbouring foreign regions every 3rd round | Ship your best good ×2, +1 Renown / Calm 2, Nobility +1 | Balloon Corps: Light Infantry + Scout | Nobility |
| **Zanjar:** monsoon traders | trade, explore | Monsoon: odd rounds sea routes +2 Gold; even rounds every Zanjar fleet gets tick 2 | Dhow Network: each Port +1 route slot (cap 7) | +1 Gold, +1 per route / a free Frigate | Dhows: Frigate, 3 Works, −1 hull, always tick 2 | Merchants |
| **Zaporova:** settlers who ride | explore, war | Settlers: a Settle asks for 3 territories | Free Host: may attack neutral land from round 1; land taken there skips "recently taken" strain | Settle with a free Militia / +2 Works, +1 Renown | Cossacks: Light Cavalry + Colonial | Army |

**Offsets:** Albis: stay off its allies. Ambara: fight in the open. Columbra: settle away from its rails. Hanlin: Sway its clients to 6+. Kaisen: attack at parity, Assault its Samurai. Morwen: land routes. Tarkhan: Reinforce and Militia. Tavaru: the other coast. Vantaro: post Watchers, Sweep. Zaporova: contest one territory of each triple.

## 10. CPU planning

`Brain.plan(snapshot, seat)` never sees rival plans.

1. **Dispatches first,** then Desk cards, then the rest of the hand.
2. **Predict rivals:** for each contestable target, run a cheap one-ply Brain for each rival on the snapshot. Market orders are predicted as last round's revealed orders; pushes as last round's at current capacity.
3. **Best-respond:** value a contested target by expected share (land: T ÷ (1 + expected rivals)); contest where strength or value is enough, otherwise go elsewhere. Discount contested cards by P(contest).
4. **Mix with noise** from its own seat stream so humans can't farm it.

| Domain | Heuristic |
| --- | --- |
| Military | Threat map: every adjacent enemy army may hit any neighbour; Muster and Reinforce at the top threat. Postures: Hold weighted by cover (70% if dug in and unscouted), Counter in the open or vs light troops, Withdraw at a visible ratio ≥2 outside capitals and forts. Approach: Flank vs visible works 70%, else terrain-weighted; never Flank garrisons. Attack at 1.2× including visible Reinforcers. Sealed Orders: last seen +20% |
| Economy | Project the net against depth; sell when expected clearing price ≥ shadow value. Berth bid = visible rivals' Route Claim + 1 if worth ≥6 Gold over the game. Overfund a wonder only if a rival is within one round of done |
| Growth | Read rival reach (adjacency, Charts, armies, voyage coasts) and value targets by expected share |
| Intrigue | Attacker estimates Security = base + 2 × E\[Watchers\] (exact with a Dossier). Defender posts by foreign-agent count × target value, seeded mix. Dossier hands feed the rival predictor |
| Society | Concert: non-leader votes Aye, spends Renown only after reserving 2 for the Diet and 3 for Scandal and only if the expected Aye total ≤ leader's Renown + 1; leader spends up to 3 if lead <10. Petitions scored by feasibility; rivals' public petitions add denial weights |
| Nations | Pick (nation, plan) by seat terrain and coast plus `NATION_PLAN_W`. Albis hires mercenaries at threat >1.3× defence with a rival casus belli. Vantaro holds Gold to the next multiple of 6 |

## 11. Build order and sim targets

**Build order in Godot** (re-run 4-, 6- and 8-seat batches after each step):

1. **Instrumentation first:** `vp_<source>_<plan>`, Standing per round, lead changes, final margin, contest and failure stats, battle results by approach × posture, `orders_failed_by_reason`, dispatch defaults.
2. **Engine:** snapshot → plans → pure `resolve_round`; gather-then-apply; keyed RNG; plan ledger and escrow; failed-order rule; dispatch tray; seat-permutation and replay-hash tests. Retire sequential mode.
3. **Scoring frame:** four Ledgers with locking, Primacy, Ambition, Realm, awards, Standing.
4. **Economy:** clearing market, Industry, routes and berths, Embargo, overdraft, wonders.
5. **Military:** orders, two ticks, collisions, persistent postures, Reinforce, ultimatum, occupation and Cede, navy missions.
6. **Growth:** split claims, voyages and fallback, Surveys, tiers, sheds, pirates, worldgen.
7. **Society:** tug-of-war, Patrons, Diet picks, Caretaker, Concert.
8. **Arcane and intrigue:** Pressure vs Security, Watch, Sweep, Veil, telegraphed Horrors, rites by step.
9. **Cards:** step glyphs, return rule, the 42 rewrites.
10. **Nations:** the new table and dealing.
11. **CPU** hooks land with each step; **online commit-reveal** and **hot-seat** last.

| Area | Stat | Target |
| --- | --- | --- |
| Engine | Seat-permutation invariance; replay hash match | 100%; 100% |
| Engine | `orders_failed` / orders | 5–12% |
| Engine | Home-only seat-rounds | 20–45% (>60% = turtling dominates) |
| Engine | Ladder decisions; stand-offs | ≤1.5 per round at 6 seats; <3% of contests |
| Engine | Human median Plan time; game at 6 seats | 70–110 s; 75–100 min |
| Balance | Plan win rate vs fair share (4/6/8 seats) | 0.85–1.15× |
| Balance | Nation win rate; natural plan picked | 0.8–1.2×; 70–85% |
| Scoring | Total VP (4 seats); own Ledger + Ambition share | 112–118; 32–38% |
| Scoring | Winner within 4 VP of second; round-12 leader wins | ≥50%; 45–60% |
| Scoring | Lead changes after round 6; last place ≥60% of winner | 2–4; ≥80% of games |
| Military | Attacker win rate; at 1:1 | 55–65%; 45–55% |
| Military | Each posture share; Flank share when available | 15–55%; 30–65% |
| Military | War plan share; "never attack" bot | 1.0–1.15×; ≤1.0× |
| Military | Wars per game (4 seats); forced peace; matched peaces | 1.5–3; ≤20%; 30–60% |
| Military | Meeting/swap battles; melees | 1–4; ≤0.5 per game |
| Military | Occupations reverted; unit type share | 20–40%; none >30% |
| Economy | Goods spoiled + dumped; price at floor/ceiling | <60; <15% of good-rounds |
| Economy | Wonders (4/8 seats); Debt Due per nation | 2–3 / 3–5; 0.2–1 |
| Economy | Unchanged default market orders | 40–70% |
| Growth | Claims contested; land per nation at rounds 4/8/12 | 10–30%; 7 / 10.5 / 13 |
| Growth | First Landfall per coast; coasts with a Primacy holder | rounds 3–6; 70–100% |
| Growth | Overseas cut-off region-rounds; shed land taken in 2 rounds | <8; >75% |
| Society | Censure triggered; passes | 1–3; 40–70% |
| Society | Minister by round 9; Caretakers; petitions met | 60–80%; 10–25%; 55–70% |
| Society | Defections; Lean flips per game | 1–2; 4–8 |
| Intrigue | Ops per nation; Success / Nothing / Exposed | 2–4; 45–60 / 25–40 / 10–20% |
| Intrigue | `watch_hit_rate`; Steal share | 25–45%; <40% |
| Arcane | Rifts; closed by non-owner; Horror hits ungarrisoned | 1.5–3; 30–50%; <50% |
| Cards | Court plays per nation-round; step-1 share | 1.0–1.4; 50–70% |
| Cards | Staff College win delta; rounds with <2 options | ≤+12 pts; <10% |
| Nations | Each power fires; ladder wins per nation | ≥70%; ≤15% of contests |

## 12. Risks

1. **The ultimatum may over-correct.** If wars fall below 1.2 per game or war plan below 0.9×, lower Cede to 3 war score or raise the Conquest cap before considering same-round crossing.
2. **Bid and contest discipline.** If the CPU or players over-contest, Energy loss on failure is the lever; if claims are rarely contested (<10%), add value to frontier regions rather than new rules.
3. **Market depth = seats** may pin prices at the floor at 4 seats. Fallback: depth = seats + 2.
4. **Commerce locking** may over-protect traders. Watch Trade above 1.10×; fallback cap 6.
5. **Coast Primacy** may overshoot explore. Fallback: +1 per coast or 3 regions needed.
6. **Shared regions** may clutter the map. Fallback: stronger minority push, or +1 strength for the majority holder on the rest.
7. **Court-only Watch turtle** may leave regions bare, so Sabotage and Incite dominate. Fallback: region base Security 2. If ops fall below 2 per nation, move Exposed to −4.
8. **Hand vision at 8 seats** may make one player an open book. Fallback: Dossiers on at most 2 rivals per nation.
9. **Persistent postures** get read by Scouts when players are lazy. That is intended, but the HUD must show "scouted" clearly.
10. **Staff College** may flatten the posture guess. Fallback: it cancels only Flank results.
11. **Plan load** at 150 s (dispatches, postures, Watch, market, cards). Standing orders are the relief valve; measure in human tests. Fallback for Desk draws: they arrive at the next refill.
12. **Concert at 7–8 seats:** free Ayes swamp the leader. Fallback: cap free votes at 3 per side. Watch "park in second".
13. **Caretaker as a flat step.** If >90% of nations have 4 Energy by round 10, move it to Diet 12.
14. **Nation outliers:** Vantaro (information plus hidden cash), Novgara's Veche, Kesselmark's Works (≤+25% over the mean builder), Samurai's restriction being all cost (fallback: +1 Walls where a Samurai army holds).
15. **Readability of melees, swaps and the all-at-once flip.** Reveal chips and one-line battle cards must be play-tested early.
16. **8-seat map size** (205+ regions). Fallback: 24 regions per seat.

## 13. Open decisions for the user

Each line: the option adopted in this spec (recommended) vs the alternative.

All eight were decided on 2026-12-19. Section 14 has the rules; where it differs from sections 1–12, section 14 wins.

1. **War notice:** instant. A declaration made in Plan lets armies cross that same round.
2. **Conquered land:** changes hands only through a peace deal (Cede). Occupation as in 3.8.
3. **Spying:** fixed, no dice, but the attacker never knows the outcome in advance because Security and Watch posts are hidden.
4. **4th Energy:** no floor for anyone. You only get it by developing into it.
5. **Brake on the leader:** none. The Concert/Censure vote is cut.
6. **Army visibility:** only the number of units is public. Type, stats and composition need a spy action.
7. **Trade points:** counted live to the end, blockades always allowed. New counterplay against blockades: coastal guns, a Sabotage Fleet operation and more (14.7).
8. **Hot-seat:** up to 8 humans. Each game picks either a round timer or Ready mode, where the round ends when everyone is ready.

## 14. Decided changes (2026-12-19)

These override anything earlier in the doc.

### 14.1 Instant war

- Declare War is a Plan order. Armies may cross into the target that same round, so the first battle can be a blind ambush.
- The defender is never caught with nothing: standing orders and postures carry over, garrisons and walled regions always Hold, and Militia muster in Home before Movement.
- **Casus belli matters more now.** Declaring without one: +2 weariness at once, a Complaint from Clergy and Nobility, and the target gets a Grievance (a just cause back) against you for the rest of the game.
- Allies: a Defensive Alliance call arrives as a dispatch, so the ally joins from the next round. An ally that set **Stand Ready** on you in its own Plan (a standing order, no cost) joins in the same round instead.
- Because ambushes are back, the anti-war levers carry the balance: occupation only, land by Cede only, the Cede price and live end-game scoring of held land. Sim target is unchanged: the war plan at 1.0–1.15× its fair share.

### 14.2 Conquered land

Unchanged from 3.8: captured land is occupied and Ravaged, and it changes hands only through a peace deal (Cede).

### 14.3 Hidden spy outcomes

- The contest stays deterministic: Pressure against the target’s Security plus its Watch posts.
- The attacker sees only its own Pressure. The target’s Security, its Watch posts and any Black Chamber are hidden, so the result is unknown until the reveal.
- A Dossier shows last round’s Watch posts and Security, which is a good guide but not a guarantee, because the target can move them.

### 14.4 Fourth Energy: develop into it

- No round-10 floor and no Caretaker.
- The 4th Energy comes only from development. There are nine routes, one per estate, each tied to a strategy path. Meeting any one of them gives the 4th Energy (max 4; a second route gives nothing extra).
- **Every route also needs that estate’s Support at 3 or more** when you claim it. So the path you develop is also the estate you court.
- Once earned it stays for the game, so a later setback can’t take your Energy away. It is checked at the Standings beat, and the Energy arrives from the next round.

| Estate | Route | Strategy path | Condition |
| --- | --- | --- | --- |
| Crown | **Minister** | Politics | Appoint a Minister at a Diet (round 6 on; Early Minister lowers the Support needed to 4) |
| Nobility | **Imperial Court** | Wide land | Hold 4 Cities |
| Workers | **Mass Production** | Build | Hold 3 Industrial regions at tier 2+, or finish the Grand Difference Engine |
| Academy | **Royal Society** | Explore / Discovery | Tier-3 capital with an Academy, or 3 Charts plus one Landfall |
| Merchants | **Chartered Company** | Trade | 5 routes paying at one Ledger, at least 2 of them overseas or to neutrals |
| Army | **General Staff** | War | End a war with a peace that gives you a Cede or an Honours term |
| Admiralty | **Naval Ministry** | Sea power | 6 ships plus a Coastal Battery, or hold a Blockade or Convoy for 3 straight rounds |
| Clergy | **Synod’s Blessing** | Arcane | Close a Rift outside your own land, or hold 2 relics at once |
| Chancery | **Bureau of Information** | Intrigue | Networks in 3 rival nations at once, or 3 successful operations of different types |

- **Pacing:** each route is tuned to land around rounds 7–12 for a nation that commits to it, and late or never for one that doesn’t.
- **Offset:** the 4th Energy is one card a round, not a win. A nation that never earns it can still win through its plan’s Ledger. Rivals can slow some routes: blockades for Chartered Company, peace terms for General Staff, Sweep for Bureau of Information.
- **Sim targets:**
  - 60–85% of nations have 4 Energy by round 12.
  - No single route accounts for more than 30% of first fourths.
  - The plan win-rate spread doesn’t widen by more than 0.05.
- **New stats:** `fourth_route_<name>` and `fourth_round`.

### 14.5 No leader brake

- The Concert of Powers and the Censure vote are cut, along with the Balance casus belli and the Censure −1 spy difficulty.
- Renown loses that use. Its remaining uses are Diet support, Early Minister, Rally and final tie-breaks. Renown earn targets drop back to v1.

### 14.6 Army visibility

- **Public:** each army’s number of units, plus fleets as a number of ships.
- **Hidden:** unit types, strength, morale, keywords and composition.
- **Seeing more:**
  - **Network** (any agent in that nation) shows each army’s composition at the round start.
  - **Dossier** adds stats, standing postures and works.
  - **Reconnoitre** is a new Influence-step operation (difficulty 1) that shows the composition and stats of every enemy army in or next to one region you name, at that round’s snapshot.
  - A Scout order still gives the scouted army’s composition.
- **Sealed Orders** is cut, since hiding is now the default.
- After a battle, both sides see each other’s full composition.

### 14.7 Trade, blockades and counterplay

- Commerce is counted live at game end. There is no banking and no late-game ban on blockades.
- A Blockade still cuts routes through that sea and stops Ports’ trade.
- **Coastal Battery** is a new building: 2 Materiel, built in a coastal region. In any sea next to it, it fires 2 guns at each enemy fleet on Blockade or Patrol during Seas, and it counts as a ship for breaking a blockade. Forts on the coast get 1 gun. A Landship can’t be built there.
- **Sabotage Fleet** is a new operation (difficulty 2) against a fleet in a sea next to one of the target’s regions where you have a network. It does 1 damage, and on a Great result the fleet must return to port next round. It is the way to break a blockade without a navy.
- **Convoy** is a new fleet mission. A fleet on Convoy escorts your routes through its sea, and a blockader there must beat it in a sea battle before its blockade counts.
- **Run the Blockade** (Merchants card, Common, 1 Energy): your routes through one blockaded sea trade at half value this round. Upgraded: full value.
- **Mines** (Industry card, Rare, 1 Energy, Exhaust): mine one sea next to your coast. The first enemy fleet that ends a round there takes 2 damage, and the mines are then used up.
- A blockader pays 1 Gold per round per sea held, which makes long blockades a cost too.

### 14.8 Hot-seat and round end

- Up to 8 humans in hot-seat, with CPUs filling the other seats. Each plans privately on the shared device behind a hand-over screen.
- Each game chooses one of two round-end modes:
  - **Timed:** the Plan timer as in 2.1, plus each player’s reserve bank.
  - **Ready:** no timer. The round resolves the moment the last player presses Ready. Optional **last-player clock:** when everyone but one is Ready, that player gets 60 s (host setting: 30–180 s, or off), then their standing orders are kept and the round resolves.
- Online games offer the same two modes. Ready mode is the default for friends and Timed for public lobbies.
- Estimated length at 8 humans: about 3–3.5 h in Ready mode. The game shows that estimate in the lobby.

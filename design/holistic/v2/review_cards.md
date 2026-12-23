# Review: the card engine against the seven other v2 proposals

I've read all seven proposals. Below, each hot spot that touches cards gets a verdict and the rule text I'd sign. After that: timing flags, then every card whose text has to change.

## Hot spots

**1. Ties.** The two candidate ladders don't really conflict: the incumbent step only matters where someone already holds the thing.
- Ladder to sign: *"Equal strength: (1) an incumbent (owner, Patron, Lean, held berth) keeps it; (2) otherwise the lower Standing wins; (3) then fewer regions; (4) then a stand-off: nobody wins, refund as for a failed order. No Disputed status, no Grievance."*
- Claims and wonders have no incumbent, so they start at step 2.
- No card or nation power touches the ladder (as nations proposes).

**2. Land claims: Growth wins.**
- Under a Works bid, the dominant move is to bid high on everything. It also hands every frontier to builders and burns Works.
- Growth's split avoids all three: territories are shared, leftovers go to strength, and you pay only for what you receive.
- I withdraw my "−2 Works, +2 Claim" Land Grant. I accept Growth's version: half Works, +1 hidden strength, starts Restless.
- Nations' Columbra "+1 Claim" maps straight onto strength.
- The losing-bid 3:1 refund then becomes moot: a short Settle gives a Settlers token and the card returns.

**3. Step order.**
- **I adopt round_engine's numbering:** 0 Accords, 1 Home, 2 Claims, 3 Influence, 4 Covert, 5 Movement, 6 Battles, 7 Market.
- **Military's ticks** run inside steps 5–6: battles resolve per tick, then sieges.
- **My Desk step stays.** It's identical to round_engine's "deck actions happen when you play them". Draws therefore stay draws, and Nations doesn't need to turn them into Prepare. If Nations prefers Prepare for the signatures as flavour, I have no objection.
- **Hostile acts on armies resolve before Movement.**
  - Fey Mist resolves in step 3 (Arcane agrees).
  - Tempest resolves at the start of step 5, before tick 1.
- **Sweep and Secret Police resolve in Home, before Covert.** Arcane agrees.
- **Market: Economy wins over me and round_engine.** Trading at the snapshot price is a free lunch, because everyone knows the price before choosing. A clearing price turns the market into a real guess about the crowd.
  - Sign: *"Market orders and market cards trade at this round's clearing price (economy §2.2)."*

**4. War.**
- No card conflict with the ultimatum.
- One fix so the notice round has a planned defence: **Muster the Reserves** reads *"2 Militia if at war, or if a declaration against you is pending, in the snapshot."*
- Ally calls arriving the Plan before the first crossing is fine.

**5. Intel.**
- **Dossier: round_engine's text wins.** It shows the target's hand (Retained cards included) and standing postures as of the snapshot, never the committed plan.
  - Postures now persist, so seeing them is real information.
  - **No +1 edge.** Information plus edge double-counts. Edges belong to Military, and the cap is ±2 per side.
- **Army strength:** I support round_engine and Military. Unit count and type stay public, which keeps plans plannable.
- **Sealed Orders becomes the opt-in way to hide strength.** For 2 snapshots it shows "?" over count and type. That gives Arcane's "hidden strength" as a priced card rather than the default.
- If strength ends up hidden by default, cut Sealed Orders and restore Informers.

**6. 4th Energy: I concede to Caretaker.**
- The round-10 floor shrinks the earned window to rounds 6–9, which is my own §7 risk.
- Caretaker keeps the Minister meaningful for 6+ rounds and still caps the drought at round 12.
- Sign: *"4th Energy from your first Minister (Diet 6; Early Minister for 2 Renown at Support 4). At Diet 12 or 15 a nation with no Minister may name its highest-Support estate Caretaker: 4th Energy, no power."*
- Folded Hour and the zero-cost cards gain value for 3-Energy seats, which is a fine offset.

**9. Posture-specific bonuses.**
- Staff College and Living Legend stay posture-neutral.
- Drill's Hold clause only makes works free (below). That's a cost, so it fits Nations' rule.

**10. Own Gold and Works.** Round_engine's plan ledger is right.
- Home-step yields are exact, so you can spend them in the same Plan.
- Nothing from a later step can fund an earlier one: Claims, Covert and Market results arrive after Home has resolved.
- So: *"credited at queue for budgeting, applied in Home"*. That satisfies Nations.

**Smaller concessions to round_engine:**
- Failed cards: *"return as one of your next draws from their deck; a card that fails twice in a row is discarded."* This replaces my "Retain once".
- Unanswered dispatches take the fixed default (leftmost Find, no war measure), not Brain's pick. That's more predictable.
- **Economy wins:** a route to a rival needs no consent.

## Timing flags in other domains
1. **Military, Reinforce:** *"if several are attacked, the one facing the most enemy power"* branches on rivals' plans during Resolve. That's a contingent order. **Fix:** Reinforce names one adjacent region in Plan. Military's own logic, "force the defender to guess", wants this anyway.
2. **Arcane, Mind Takers:** *"the placed agent may operate this round"* chains two of your own orders across steps, which round_engine §2.1 bans. It's not timing, but it is an exception. Print it on the rite, or drop it.
3. **Arcane, Black Chamber at cost 0 with Retain:** played every round at no cost, it's autopilot. Keep cost 1 (see below).
4. **Clean:**
   - Military's Evade and Pillage-becomes-battle are posture-like outcomes, fixed by published rules.
   - Bushido's "if weaker" changes a gain, not an order.
   - Scoring's annex check runs at a fixed step.
   - Economy's Embargo-first-in-Claims is a fixed step order.

## Cards whose text must change
Steps use round_engine's numbers.

| Card | New text (cause) | Step |
|---|---|---|
| Land Grant | Settle at half Works, +1 strength (hidden); starts Restless. + starts Loyal (growth) | 2 |
| Charter | Exhaust: +1 route slot; open 1 route with no Energy; to a neutral, +2 Route Claim (economy berths, no consent) | 2 |
| Trade Fair | Sell up to 3 at the clearing price, outside the volume cap (economy) | 7 |
| Speculation | Retain, 1 Energy: buy up to 3 with no spread, or sell 3 at +1, at the clearing price, outside the cap. + up to 5 (economy) | 7 |
| Black Chamber | 1 Energy, Retain: Court Security +3 this round and next; an op against you that comes out Nothing is Exposed. + cost 0 (arcane) | 1 |
| Secret Police | Sweep: each foreign network loses 2 agents, owners named; Calm 1; Court Security +2 this round and next. + cost 0 (arcane) | 1 |
| Staff College | Retain: this round, the approach/posture table gives no edge, cover loss or cut-off *against* this army. + also +1 edge (military table) | 6 |
| Drill | An army: +1 edge this round; if it Holds without moving, this round's field works cost no Gold (military works) | 1/6 |
| Forced March | An army moves in tick 2 and may attack there; +1 weariness (military) | 5 |
| Muster the Reserves | …2 if at war or under a pending declaration in the snapshot (military) | 1 |
| Expedition Grant | Survey within 3 of your land, sloop or army, no Gold; place a Chart; the find dispatch offers 3 (growth) | 2 |
| Hydrographic Survey, Old Map | Launch in Home; the landing contest is in Claims on arrival (growth), not at Seas | 1→2 |
| Naval Estimates | Keeps its printed exception: the new ship may move this round (military bars new units from moving) | 1/5 |
| Envoys | Two Sways (+1 each, no Gold) into the tug-of-war sum; may target any polity you have a route to (scoring) | 3 |
| Administration, Royal Decree, Charity, Secret Police (Calm) | Calm becomes the owner's "no Lean" push in step 3, plus Relief at Realm (scoring tug-of-war) | 1 + 3 |
| Coronation | "3 estates come forward" → "one extra estate comes forward" (Novgara already has 3) | 1 |
| Cooperatives | Token = the merged Settlers/Homestead pool (growth) | 1 |
| Sealed Orders | "?" over unit count and type (round_engine visibility); cut if strength is hidden by default | 1 |
| All step glyphs | Renumber: Covert = 4, Movement = 5, Battles = 6, Market = 7 | — |

No change needed: Feudal Levy, the Diet queue (scoring lists it), Lecture Circuit, Lost Library, Folded Hour (Desk), Measures, Hereditary Estates, Sanctuary, Mass Production, Rail Bonds, Foundry Contract, Overtime, Union Pact, Sermon, Polytechnic, Living Legend.

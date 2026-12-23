# Cross-review — Arcane & Intrigue designer

## 1. Conflicts and recommended resolutions

| Conflict | Resolution |
|---|---|
| **Expeditions:** my reach-and-pick vs growth's map-placed face-down Discovery tokens and Far Coasts | **Merge.** Use growth's map: every wild region and sea zone carries a Discovery token. An expedition **targets a token in reach**, which flips it. The flipped token is **always one of the face-up options**, alongside 1 (Survey) or 2 (Expedition) cards from the encounter deck. Pick one. Far Coasts and Charters belong to **Sail** only; an expedition never claims a Charter. Cut my "Colony Lead" card; `colony_encounter` dies as growth says. Circle markers and landmark hints are kinds of Discovery token. |
| **My Arcana VP track vs scoring's Discovery Ledger** | **Drop Arcana.** Relics, landmarks and the Door go into the Discovery Ledger as scored live: relic 1 VP when found, first to activate a landmark +2, Door 3. |
| **Relic "hold vs spend" vs live scoring** | Keep the choice while scoring live: a relic scores 1 VP when found, and **invoking it removes that VP**. |
| **Rift-closing VP** | Cut. Closing a Rift gives +2 Renown and **counts as a battle won** (Glory award, Army petition, war score if you are at war with the owner). |
| **Horrors vs military's neutral armies and postures** | A Horror is a neutral army built from military's roster: Line-stat units with the *Arcane* keyword, strength 3→6. It **always uses posture Counter** and never Withdraws. Military's *Arcane* keyword (hits ignore cover and works, banishes) is exactly the counter I wanted. Entering a foreign Rift region is a "Defence" approach that needs no war goal; the army must leave the round after the Horror dies. |
| **Battle Mages** | Adopt military's stats (build [3, {}, 2 mages]). My addition: **+1 strain per battle fought**. |
| **Synod Wardens:** nations says Mages without a circle; military says Line + *Arcane (banish only)* | Take **military's version**. It needs no mage pool and is easier to read. |
| **Grievance vs casus belli / Infamy / pacts** | Military already lists "claim **or grievance**" as a casus belli, so my Grievance *is* that token. An Exposed spy or a counter-intel catch gives the victim a grievance against the spymaster for 6 rounds. **No Infamy from spying**, so Infamy stays a war-only gauge. Under growth's pacts, an Exposed operation against a pact partner **ends the Non-Aggression Pact** but is not a betrayal. |
| **Incite** | Adopt growth's definition: covert Sway, giving +1 Influence and setting the Lean. Drop my "Agitators into deck". This puts Incite on the loyalty ladder. |
| **Dossier** | Adopt military's use: a dossier **reveals the target's postures**, plus hand size and plan. Drop my flat +1 edge; the posture reveal *is* the edge. Duration 3 rounds. |
| **Sabotage** | One operation, chosen at resolution. If not at war with the target: its region **produces nothing next ledger** (economy's shared status). If at war: **+1 war weariness**, as military suggested. |
| **Pilfer (economy) vs Steal** | **Merge into Steal:** take 2 Gold **or** up to 3 goods from their warehouse. On a Great result, a relic or an enhancement blueprint instead. Bonded Warehouses and Forts add Security for goods theft. |
| **Vantaro** (sabotage and steal perk) | Sabotage is universal now, so re-point Council of Ten to: +1 network cap (4) and +2 on operations against route partners. |
| **Rites vs economy converters** | Rename Druid "Harvest" to **Bounty** (economy's region face is called Harvest). Make the economy rites converters, as economy asked: Alchemists **2 Grain → 2 Materiel or 2 Luxuries** (overchannel +1). Syndicate Smuggle stays (export capacity +2, ignores blockade). Hedge Labour gives +3 Works to the **national Works pool**. With economy's 3 goods, Transmute's "any → any" reads cleanly. |
| **Arcane enhancements** | Economy keeps the mage cost and asks for no goods. I agree: no mage means +1 strain, not "no effect". |
| **Fey Debt and magic issues vs scoring's Resolve/Bite** | **One magic issue card only: Fey Debt.** Resolve: 1 Energy + 1 Luxuries. Bite: pay 1 Gold, or a region turns Restless. Held at game end: −1 VP, filed under scoring's **Debts** line. Cut Magical Incident (strain is visible now), Demonic Breach (now a Rift map status) and Hex (the "curse" demand becomes "take a Fey Debt"). |
| **Circle renewal beat** | Renew demands at the **Diet** (rounds 3/6/9/12/15), not every 4 rounds. |
| **Tavaru's Mana** (+1 favour per card played in a circle region) | Compatible with my rules. Cap it at +1 per circle per round, or Tavaru reaches Devoted by round 4. |

## 2. Changes to my own proposal

1. Arcana track deleted. Relic, landmark and Door VP go into the Discovery Ledger (live). Landmarks no longer pay for being held at the end. Rift closing pays no VP.
2. Expeditions use growth's tokens, with the flipped token always among the face-up picks. Reach tiers drop to **Survey** (2 Gold, token + 1 card) and **Delve** (the Hole). The 4-Gold "Far" tier is absorbed by growth's Sail.
3. Seven operations become **five**: Steal (Gold or goods), Dossier (postures), Incite (Influence/Lean), Sabotage (no output or weariness), Seed the Veil. Suborn is cut. The Assassins' Guild rite becomes "+3 on your next operation, and it cannot be Exposed".
4. **Heat is replaced by "one operation per rival per round."** Same effect, no counter to track.
5. The Fey Court bargain row is cut. Fey Bargains exist only as encounter cards and as the Fey Grove overchannel. The Mirror wonder: "Fey Debt you take is halved (round down)".
6. The Itinerant pact is cut.
7. Veil states go from 3 to **2**: Calm (threshold 5) and Torn (Veil track ≥ 25: threshold 4, and the worst region tears).
8. Intelligence VP follows scoring's overlay, renamed **Intelligence** because "Dossier" is now an operation. See §4.

## 3. Complexity: what I would cut across all six proposals

A new player is being asked to learn the following. Each line marks what I would cut or merge.

- **Arcane (mine):** strain, overchannel, Rifts/Horrors, rite cards, Devotion, networks, counter-intel. **Cut:** Heat, Suborn/Assassinate, the Fey row, Thin, Itinerant (done above). Possible further cut: Devotion (favour max 2, no Devoted perk) if testers struggle.
- **Military:** posture × approach (3×3), plus Support, plus Probe, plus Walls, war score, weariness and Infamy.
  - Cut **Probe**, making it 2 approaches × 3 postures. Keep Support; it is the defender's best tool.
  - **Fold Infamy into relations**, as military itself offered. Three war gauges is one too many.
- **Growth:** Lean, Influence, Hold, Pull; Homestead tokens; Buy-out; Escort; Partition; NAP; alliances.
  - Cut **Buy-out** (griefable, small).
  - Defer the **Partition** to a later pass; it is a whole scripted subsystem.
  - Drop terrain Hold, as growth's own fallback suggests.
- **Economy:** price track, buy and sell, shared warehouse, dumping, three card faces, activation costs, embargo, concessions with nationalise.
  - Cut **Nationalise**.
  - Make Grain spoilage above 6 a warehouse rule rather than a separate one.
- **Scoring:** 4 Ledgers, Charter steps, Diet, Favour, Ministers, Laws, Loyal Estates, Awards.
  - Cut **Loyal Estates**; it double-counts Favour.
  - Laws with supporter and opponent are fine.
- **Nations:** two perks, a sig choice, a variant and an enhancement each. Fine, but drop bookkeeping-heavy perks: Albis's per-war Gold count and Zanjar's odd/even rounds.

Rule of thumb for the integrator: any mechanic that needs a new gauge **and** a new card type **and** a new map marker should lose one of the three.

## 4. VP budget

Scoring's table (≈27.6 per nation, ≈110 per table) should be the **hard cap**. Every other domain's VP must land *inside* a Ledger, not beside it. What to drop or fold:

| Proposal | Addition | Recommendation |
|---|---|---|
| **Mine** | Arcana track, about +5 | **Drop**; fold into the Discovery Ledger (net 0) |
| **Mine** | Landmark held, Rift VP | **Drop** |
| **Mine** | Intelligence first-success-per-type, cap 4 | Shrink to scoring's overlay. Non-subvert: 1 VP per **distinct operation type** succeeded, cap 2 (keeps my variety incentive). Subvert: 1 per success, cap 5. **Drop "double vs leader"**: Seed the Veil and Sabotage already make the leader the natural target, and doubling invites dogpiles. |
| **Mine** | Fey Debt −1 each | Keep (negative; it is the price of the loan) |
| **Growth** | Charters +1 each | Count as **Discovery Ledger points**, not separate VP |
| **Growth** | Patronage VP, cap 3 | Keep as the **Kingmaker award** only, not a separate track |
| **Growth** | Dominion milestones 8…24 | **Use scoring's** 12…26 (Dominion is the small generic spine) |
| **Economy** | Trade network ~14 per table | Inside the **Commerce Ledger** (cap ≈8 per nation) |
| **Economy** | Development per T3/City | Inside the **Works Ledger** |
| **Economy / Scoring** | Wonder 3 VP | Both agree; keep |
| **Military** | "Realm defended" +2 | **Drop.** Liberation (Conquest Ledger) and the Long Peace award already cover the defender. |
| **Military** | War goals by type | Inside the **Conquest Ledger** via Dictated Peace |
| **Scoring** | Loyal Estates (±1 each) | **Drop** (see §3) |

Net effect: no domain adds VP outside the Ledgers. The arcane and intrigue footprint is the Discovery Ledger share for relics, landmarks and the Door (≈2–3 per table), Intelligence (≈2 plus subvert), and Fey Debt (negative). That is within scoring's 2% and 9% budget lines.

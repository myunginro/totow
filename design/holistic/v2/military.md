# Military v2: simultaneous turns, no timing

Military designer. Confidence: **H** high, **M** medium, **L** needs a sim. Builds on MERGED_v1 (Military) and `../simultaneous.md`. Unit stats, Walls, weariness sources and the peace-term prices carry over from v1 unless changed here.

## 1. What simultaneity breaks

1. **Attacks are no longer actions on a still target.** Armies move at once: they meet on the road, swap across borders, or hit empty regions.
2. **Surprise wars can't be answered** without reactions. That feeds war's 1.2–1.5× win share.
3. **Dead mechanics:** the Scout call-off, Change of Orders (in any Armed or Standing form) and Support's "loses next action" clause. The posture table survives, because it was already pre-committed.
4. **Retreat targets** must be known before Resolve, and can be entered by another army in the same tick.
5. **Offers wait a round:** peace, alliance calls and war measures become dispatches.
6. **Siege relief and Pillage interception** become planned collisions.
7. **Landings and the Frigate evade** are decided by position, not by who moves first.
8. **Two nations attacking the same neutral region** need a contest rule.

## 2. Proposal

### 2.1 Army orders (H)

Each army gets one order per round in Plan. **Orders persist:** an army you don't touch keeps its posture, siege or mission, which keeps Plan inside 150 s.

| Order | Energy | Notes |
|---|---|---|
| **Stay** + posture (Hold, Counter, Withdraw, Reinforce) | 0 | Default |
| **March** 1 region (own, wild, ally's) | 0 | |
| **Attack** an adjacent enemy region (at war) or a neutral region | 1 | Pick an approach: Assault or Flank |
| **Storm** a walled region | 2 | Assault only |
| **Invest** an adjacent walled region | 1, first round only | Persists until changed |
| **Pillage** an adjacent enemy region | 1 | Raider units only; the army does not move |
| **Land** from an adjacent sea | 1 + the attack | Needs Transports there |

- Postures are free to change in every Plan.
- Units mustered this round (Home step) appear before Movement. They can defend this round but not move with an army.
- Raising Militia where you expect an attack is the planned replacement for a reaction. **Muster the Reserves** is the defensive card (H).

### 2.2 Movement in ticks (H on structure, M on edge cases)

- **Tick 1:** every army and fleet takes its first step at once. Then all tick-1 battles resolve.
- **Tick 2:** only armies with a second step move: all-cavalry armies, and Forced March. An army that fought in tick 1 stops.
- A second step may attack only under Forced March. Then tick-2 battles resolve.
- **Then:** sieges, Pillage and Bombard, which apply only if the army still stands.

**Collision rules** (no seat order anywhere):

| Case | Result |
|---|---|
| A attacks a region where B's army stands | Normal battle. B's posture applies, plus any B armies set to Reinforce next door |
| A attacks a region with no army | Battle against the region garrison (1 Militia per tier, +1 Line with Fort or capital). Garrisons always Hold, and Flank gives no bonus against a garrison or Walls |
| A and B (at war) enter the same region in the same tick | **Meeting engagement:** fought in the open (no cover, no works, approach and posture ignored). The winner takes the region |
| A and B (at war) swap across one border | Meeting engagement at the border, in the open. The winner completes its move; the loser falls back |
| Several of one side's armies, or co-belligerent allies, enter the same region | They fight as one side. The approach is the one set on the largest army |
| Two nations not at war attack the same neutral region | Both fight the garrison as one side. If the garrison falls, the side with more surviving power takes the region (tie: lower projected VP); the other falls back. No battle between them |
| Three or more sides at war in one region (**melee**) | The strongest side by power fights all the others as one side. If the others win and some of them are at war with each other, they then fight a meeting engagement |
| Armies of nations not at war | Never fight. They may share wild or allied land |

**Retreat (H).** Every army has a **fallback** region. By default it is the adjacent own region nearest your capital that held no enemy army in the snapshot; you may set it in Plan.
- A losing attacker falls back to the region it came from, or to its fallback if that region was entered.
- A defender that loses or Withdraws goes to its fallback. If that region was entered by an enemy this tick, it goes to any other free own neighbour.
- If there is no free region, the army **surrenders**: destroyed, and the enemy gains +2 war score.
- Pursuit losses are unchanged (`battle.gd`). Winners never follow.

### 2.3 Postures and approaches (M on the numbers)

1 edge = ±8% damage (the existing `battle.gd` scale). The cap stays at ±2 per side.

| Approach ↓ / Posture → | **Hold** | **Counter** | **Withdraw** |
|---|---|---|---|
| **Assault** | Defender keeps full cover and works, +1 edge | Open fight: no cover, no works | Defender leaves intact before contact. Attacker takes the region and +1 war score |
| **Flank** (needs Light Cav, Light Inf or Heavy Cav, or more units than the frontage) | Cover halved, works ignored; attacker +1 edge | No cover; defender +1 edge | Cut off: no cover, attacker +1 edge, full pursuit |

Matching pennies with a bailout. Hold wants Assault and fears Flank; Counter the reverse; Withdraw saves the army against Assault and is ruined by Flank. Rough terrain favours Hold, open ground Counter. An army that can't Flank (no light troops) is read at once and the defender just Holds.

**Reinforce** (was Support): the army joins the defence of one adjacent own army or walled region that is attacked this round; if several are, the one facing the most enemy power. If itself attacked, it fights as Hold without works. No next-action cost. Two attacking armies threatening two regions force the defender to guess where to Reinforce.

**Information: persistent hidden postures (M).** Postures stay set until changed and are hidden, except:
- **Works are visible.** A Hold army with works ≥1 shows a "dug in" badge.
- A **Scout** (Light Cavalry) shows the snapshot postures of every enemy army adjacent to it. The owner sees an eye marker on any scouted army.
- A **Dossier** shows all of a target's postures and works.

Scouting shows what they were doing; the guess is whether they change. Leaving Hold resets works, so dodging a read costs a dug-in defender.

**Field works.** +1 per round in Hold if the army didn't move, 1 Gold each, max 2 (3 with Engineers). Any other posture resets works to 0.

**Neutral kingdoms:** garrisons grow 1 Line every 5 rounds (cap 4), sister regions Reinforce at half strength, always Hold, no Flank bonus. A strength-and-Walls check, deliberately guess-free.

### 2.4 Sieges, Pillage, landings, navy (M)

- **Invest:** at the War beat, +1 progress, +1 per Breach or Sapper unit (max +3); a Monitor in the adjacent sea adds +1. The garrison loses 1 hp per unit per round unless a friendly fleet holds an adjacent sea at the end of Movement. At progress = Walls, the walls are breached.
- **Relief:** a relief army attacks the investing army, which fights as Hold without works. The besieged garrison automatically joins the relief side as Reinforce (a sally with no order needed).
- **Storm:** attacks the walls now. Assault vs Hold with Walls cover; Guards +1 edge. Ambara's Fastness: can't be Stormed.
- **Pillage:** resolves after battles. It **fails and becomes a battle** if any enemy army stood in or entered the target this round, or an enemy Reinforce army is adjacent to it. The raider attacks with Flank. Otherwise the region is Ravaged, the raider takes its next production, and the victim gains +1 weariness. Not the same region two rounds running. Tarkhan pillages for 0 Energy.
- **Fleets:** they move by the same tick rules (an all-Frigate fleet moves 2 seas). A sea battle has no posture guess: guns × hull, as today. Missions **Patrol** and **Blockade** persist like postures.
- **Evade** (pre-committed): a fleet of only Frigates and Sloops set to Evade slips to an adjacent sea instead of fighting a fleet with at least 1.5× its guns. This replaces the d6 roll.
- **Landing:** if an enemy Patrol fleet is in the landing sea at the end of tick 1, all of the lander's warships there fight it first. If they lose, the landing fails: the army stays in port and the Energy is spent. Non-Marines take −1 edge; a Marines-only landing counts as Flank.
- **Blockade:** applies at the War beat if the blockader holds the sea after Movement.

### 2.5 War, alliances, peace (M)

**Declaration is an ultimatum (M, key change).**
- A declaration is a Plan order. It takes effect at the War beat.
- **Armies may cross the border from the next round.**
- The defender gets one Plan to muster, Reinforce, set postures and answer its ally's call. It still doesn't know *where* the blow lands.
- Declaring is allowed from round 3, so the first crossings come in round 4, which lines up with the Dawn truce and neutral land opening.
- A declaration without a casus belli gives every nation a Grievance for 6 rounds and −2 Renown (as in MERGED).
- Mutual declarations in the same round make one war. Each side needs its own casus belli.
- Routes between the belligerents are cut at the War beat.

**Defensive Alliance.**
- The call arrives as a dispatch in the Plan *before* the first crossing. Joining counts as declared on the same date, so the ally can strike in the attacker's first crossing round.
- Allied armies may enter each other's land and fight as one side.
- Declining ends the alliance (−3 relations, −2 Renown).
- Only a defender's ally is called.

**Occupation, not annexation (M).**
- A region taken in war is *occupied*: Ravaged for both sides, +1 war score per round to the occupier.
- It **reverts** at the War beat if no occupying army is in it or adjacent to it. For the owner, that counts as Liberation.
- Land changes hands only through the **Cede** peace term.
- The Conquest Ledger counts ceded land held 3 rounds. Occupations at game end score nothing (denial only).

**Peace.**
- Plan N: either side places one offer priced on the snapshot war-score lead (white peace any time). Plan N+1: the other side answers by dispatch. Acceptance takes effect at a new **Resolve step 0 (Diplomacy)**; orders crossing into the former enemy fail with a refund.
- Matching white-peace offers in the same Plan take effect that round. An offer is void if a region it cedes is no longer occupied.
- At weariness 10, an affordable offer is auto-accepted (the dispatch reads "Forced").
- Terms and prices are as in v1: Cede 4 (capital 8), Reparations 3, Honours 4, Disarm 3, Release 2.

**Weariness:** as in MERGED, applied at the War beat. Adopt round-flow's **two-front relief**. War measures arrive as dispatches at weariness 3, 6 and 9.

### 2.6 Roster (H)

Keep the 11 units. Their roles now include the posture game:

| Role in the guess | Units |
|---|---|
| Enable Flank | Light Cavalry, Light Infantry, Heavy Cavalry |
| Read postures | Light Cavalry (Scout); a Dossier |
| Punish Hold | Battle Mages (ignore cover and works), Artillery (Breach), Engineers + Guards against Walls |
| Win meetings (open field) | Heavy Cavalry (double cavalry terrain bonus) |
| Cheap planned defence | Militia (Home Guard) via Muster the Reserves |
| Cross water | Marines |

All-cavalry armies get tick 2. Muster affinity, mercenaries and variants are unchanged.

## 3. Interfaces

- **Round flow:** add Resolve step 0 (Diplomacy). Battles resolve inside each Movement tick (two ticks), then sieges, Pillage and Bombard. The War beat applies declarations, occupation, reversion, war score and weariness. Orders persist. Change of Orders and Armed/Standing cards are cut; Staff College is accepted.
- **Cards:** Forced March gives +1 tick and may attack on the second step (+1 weariness). Muster the Reserves is the defensive answer. Cut Dispositions.
- **Growth:** an army in wild land in the snapshot gives +1 Claim (Escort). Occupied land is not owned. Reversion counts as Liberation.
- **Economy:** occupied regions are Ravaged; war cuts routes at the War beat.
- **Scoring:** the Conquest Ledger counts only ceded land held 3 rounds; occupations at game end score 0.
- **Arcane / intrigue:** a Dossier reveals postures and works (no edge).
- **Nations:** Zaporova attacks neutrals from round 1 (neutrals need no ultimatum); Tarkhan pillages for 0 Energy; Ambara can't be Stormed.
- **CPU (`Brain.plan`):**
  - Threat map from the snapshot: every adjacent enemy army may hit any neighbour. Muster Militia and Reinforce at the top threat.
  - Postures from a seeded mix: Hold weighted by cover (70% if dug in and not scouted); Counter in the open or against light troops; Withdraw at a visible ratio ≥2 outside capitals and forts.
  - Approach: Flank vs visible works 70%, else a terrain-weighted mix; never Flank garrisons.
  - Attack at 1.2× including visible Reinforcers.
  - The mix must stay random or humans farm it.

## 4. Offsets

| Threat | A non-pursuer's answer |
|---|---|
| Surprise war | The ultimatum round: muster Militia, Reinforce, call the ally |
| A larger army | Hold plus Reinforce plus works; Withdraw to save the army; Walls make the attacker Invest |
| Dug-in turtle | Flank, Mages and Artillery; Invest bypasses the guess; multi-threat beats Reinforce |
| Pillage | One adjacent Reinforce army turns it into a battle |
| Losing land | Occupation reverts without an army in or next to it; ceding costs 4 war score; forced peace caps the damage |
| Blockade | Monitor (round 4), Patrol, overland routes |
| A conqueror with momentum | Grievance, Balance casus belli, alliances, weariness, the 3-round hold on ceded land |

**Always turtle?** No: Flank beats Hold and works are visible. A turtle scores no Conquest and pays Gold for works. **War too strong?** The ultimatum, occupation-not-annexation and the cede price cut what war takes.

## 5. Cuts

Scout call-off; Change of Orders, Armed and Standing cards, Dispositions; postures inside meeting engagements; Flank against garrisons and Walls; Sally as an order; Reinforce's next-action cost; the d6 evade; marching units mustered this round. Already cut in v1: commerce raiding, war goals, Probe.

## 6. Test targets

| Stat | Target |
|---|---|
| Army-vs-army attacker win rate | 55–65%; 45–55% at 1:1 |
| Posture pick share (Hold / Counter / Withdraw) | Each 15–55% |
| Approach share (Flank) | 30–65% when available |
| War plan win share | 1.0–1.15× (today 1.2–1.5×) |
| "Never attack + max Militia/Hold" bot win share | ≤ 1.0× |
| Wars declared (4 seats) | 1.5–3 per game; length 3–5 rounds |
| Forced peace | ≤ 20% of wars |
| Meeting / swap battles | 1–4 per game |
| Melees | ≤ 0.5 per game |
| Surrenders | ≤ 1 per game |
| Orders failed (military) | < 10% |
| Units mustered per nation | 6–12; no unit type > 30%; each non-Landship ≥ 3% |
| Invest / Storm / Pillage per game | 1–3 / 1–2 / 2–5 |
| Occupations reverted | 20–40% of occupations |

## 7. Risks and open questions

1. **The ultimatum may over-correct.** War may fall below 1.0×. The fallback: a declaration *with* a casus belli may cross the same round. Sim both.
2. **Melee and swap edge cases** need a readable reveal: two arrows clash at a border icon, plus a one-line card per battle ("Assault ✕ Hold → defender holds, −3/−5"). Test with players.
3. **Persistent postures:** lazy players never change them, so they get read by Scouts. That is fine, but the HUD must show "scouted" clearly.
4. **Occupation vs ownership** may conflict with growth or scoring if they assumed land flips on capture.
5. **Neutral battles are guess-free.** Check that the neutral buffet stays bounded by garrison growth and Walls.
6. **Two ticks only.** Rail movement or a third tick is not supported; that is deliberate.

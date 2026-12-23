# Arcane and Intrigue v2: simultaneous, no timing

Builds on MERGED_v1 §Arcane and intrigue. Spies are the domain that changes most. The Veil changes least.

## 1. What simultaneity breaks

| v1 rule | Problem now |
|---|---|
| Black Chamber (Reaction) | Banned. Defence must be planned. |
| Dossier reveals postures | Postures are picked blind in the same Plan. Nothing to reveal. |
| d6 vs d6 spy rolls | Dice hide the real guess. The defender's hidden allocation should be the uncertainty. |
| Passive Security | The defender has nothing to plan. |
| Counter-intel vs same-round op; two thieves on one prize; relic invoke vs Steal | No order or contest rule. |
| Several armies enter a Rift | simultaneous.md makes them melee: a shared threat becomes a war. |
| Horror hits "the weakest neighbour" | Unplannable surprise. |
| "Next battle", relic Now/Order tags | Tags are gone. Each effect needs a resolve step. |

## 2. Proposal

### 2.1 Information: what is hidden and what pays to learn (high)

The **hand** is the best predictor of a blind plan: where a rival can muster (Land cards), whether they can force-march, whether they hold Secret Police or a Rite.

| Layer | You see at every Plan start |
|---|---|
| Public snapshot | Map, strain, Rifts and Horror targets, Reliquary, circle favour, the number of foreign agents in **your** realm (not whose) |
| **Network** (1+ agent in a rival) | Their Gold, goods, mages, home-spy count, exact army strengths |
| **Dossier** (op or Scry, 3 rounds) | Everything a network shows, plus their **full hand** (Retained cards included), last round's Watch posts, and **+1 edge in battles against them** |

A successful Dossier or Incite is silent. Steal and Sabotage are visible but anonymous ("an agent took 2 Gold"). An owner is named only when they are Exposed or Swept.

### 2.2 Operations: a blind contest against planned Watch (high on structure, medium on numbers)

Two-sentence rule: *"Your Pressure is 1 + 2 per agent you have in that nation. You beat their Security at the target if you are higher, and if you fall 3 or more short your agent is caught."*

**In Plan, the attacker** plays an Operation (Covert face of any Land card, 1 Energy). They name the type, the rival and the target: the **Court** for Steal and Dossier, or a **region** for Incite and Sabotage. Maximum one operation per rival per round.

**In Plan, the defender** posts each home spy as a **Watcher**, free, like a posture. A Watcher goes on the Court or on one region. Unposted spies default to the Court.

| Security at target | Value |
|---|---|
| Court | 3 |
| Region | 1, +1 army there at snapshot, +1 Fort, +2 City or capital |
| Each Watcher posted there | +2 |
| Black Chamber (Court) | +3 |

| Op | Difficulty | Success | Great (margin 4+) |
|---|---|---|---|
| Dossier | 0 | Dossier for 3 rounds | 5 rounds |
| Steal | 1 | 2 Gold or up to 3 goods (chosen in Plan) | the relic named in Plan, else double |
| Incite | 1 | +1 Influence there, Lean to you (joins the Influence sum) | +2 |
| Sabotage | 2 | region Ravaged; at war, +1 weariness instead | both |

**Result.** Margin = Pressure − (Security + difficulty).
- 1 or more: Success.
- −2 to 0: Nothing.
- −3 or worse: **Exposed**. You lose 1 agent (all of them at −6), you lose 1 Renown, you are named, and the victim gains a Grievance against you.

No dice. The only unknown is where the defender posted and what they played, and that is exactly what a Dossier shows. Example: 3 agents (Pressure 7) Steal from an unwatched Court: 7 − 4 = 3, Success. Against 2 Watchers: 7 − 8 = −1, Nothing. 2 agents (5) against 2 Watchers: −3, Exposed.

**Contests.** Every attacker on the same target resolves separately against the same Security. If thieves want more Gold or goods than exist, they split evenly and the remainder goes to the lower projected VP. Two Greats on one relic: the higher margin takes it, a tie goes to the lower projected VP, and the loser takes double Gold instead.

**Networks.** Infiltrate (Covert face, 1 Energy) adds 1 agent to a rival network (maximum 3 per rival). It needs no roll. Agents placed this round cannot operate until next round. Recruit costs 3 Gold (maximum 2 a round, 6 spies total), resolved in Home. Every nation starts with 1 spy at home.

**Sweep** (counter-intelligence: the Covert face at home, or Secret Police) resolves in **Home**, before operations. Each foreign network in your realm loses 1 agent (2 with Secret Police). Expelled agents go home. You learn each network's owner and size, and you get a Grievance against them. It is a planned bet: spend 1 Energy now because you expect a raid.

**Black Chamber** (Chancery, C, 0, Retain): Court Security +3 this round and next. Any operation against you that comes out Nothing is Exposed instead (upgrade: +5). The first round is a hidden defence. The second is public deterrence after the reveal.

Ops open in Ambition (round 4). Infiltrate and Sweep are allowed in Dawn.

### 2.3 Rites and the Veil under one resolve (high)

Rites keep MERGED costs (1 Energy + 2 mages + 1 strain; overchannel +1 mage, +2 strain). Each rite gets a fixed step. Targets come from the snapshot. If the target is gone, the rite fails: mages are refunded and the Energy is spent.

| Step | Rites |
|---|---|
| Home | Bounty, Labour, Alchemists, Necromancers, Lecture, Ward, Shamanic reveal, calm |
| Influence (with operations) | Sisterhood Scry, Mind Takers, Clerics Exorcise, Druid Ravage, **Fey Mist** |
| Movement | Fair Wind, Tempest |
| Battles | Battle Magic and Sap the Walls (**this round**, not "next battle") |

- **Fey Mist** (Fey Grove overchannel): a named enemy army in or next to your land **cannot move this round**. Its move orders fail and are refunded. It is a blind guess, so it works as planned defence.
- **Mind Takers** changes: the placed agent **may operate this round**, which is the rite's edge over Infiltrate.

**Strain counts only at the Realm beat.** All strain added and removed this round is summed first. Then every region at **4 or more** tears into a Rift, and then every region loses 1. That gives a two-round warning a player can read: the Veil lens shows "3 → tears if anything adds 1". A neighbour can plan for it. The owner can Ward the same round. Strain in your land comes almost only from your own magic. The one exception is Battle Mages fighting there, and both sides' Battle Mages add strain. The global Veil track stays cut.

### 2.4 Rifts and Horrors: a telegraphed neutral threat (high)

- **Horror:** strength 3, +1 a round, maximum 6. It strikes **every second round**.
- **The target is shown on the map at the start of Plan:** the adjacent region with the lowest defence strength at the Realm beat, with ties going to the owner with higher projected VP. Defenders get a full Plan to garrison it. The Horror moves in Movement and fights in Battles. It always takes posture **Counter**, so the puzzle can be learned (military confirms this).
- **Rift Truce:** inside a Rift region, armies of nations not at war with each other don't fight each other. They sum their strength against the Horror as one side. Nations at war use the normal melee rules.
- **Credit:** the closer is the side that committed the most strength. A tie goes to the lower projected VP. The closer gets +2 Renown, +1 Conquest Ledger and a battle won. Other contributors get +1 Renown. **Closing a Rift in your own land gives Renown only**, so you can't farm points by tearing your own land.
- **Entry:** any army may enter a foreign Rift from an adjacent region without war. The round after the Horror dies, the engine gives it a forced move home, shown in the reveal.
- **Drowned Bell / Clerics overchannel** close a Rift in Home. Armies that marched in find it empty, and their move still happens. That is step order by kind, published, not who came first.

### 2.5 Relics and the Reliquary (high)
The Reliquary is face up. Every invoke (0 Energy) resolves in **Home**, so invoking protects a relic from a same-round Steal. A thief whose named relic is gone takes double Gold. A capital capture seizes one relic, chosen in a **dispatch** next Plan. A relic held at the end is worth 2 Discovery. Invoking it gives that up.

### 2.6 Circles and mages (high)
You court only circles in **your own** land (1 Energy + demand). The "?" markers make wild circle regions hot Claims contests, which growth settles. Renewal is a secret pick in the Diet plan. Mages refill each round. Rivals see your mages only through a network.

## 3. Interfaces

| Domain | I need | I give |
|---|---|---|
| Military | Rift Truce exception to melee; army strength hidden except through Scout or network; +1 edge hook; Horror always Counter; forced move home; Fey Mist cancels a move | Horrors as round-4+ neutral targets; Battle Mage strain |
| Cards / round flow | Covert face on Land cards; Black Chamber and Secret Police text above; Sweep in Home, operations in Influence; "agents placed this round can't act" | Rite and relic step table (replaces Now/Order tags) |
| Growth | Incite joins the Influence sum; circle markers raise Claim value; Survey contest rule | Lean and Influence from Incite |
| Economy | Market orders capped by stock after Steal (Steal is step 3, Market step 6); Ravaged status | Steal of goods |
| Scoring / diplomacy | Grievance from Exposed and Sweep; Rift +1 Conquest (not own land); Intelligence 1 per distinct op type (max 2, subvert 5); Debts | — |
| UI | Watch posting on the map like postures; covert readout line "? → Vellaine Court: Steal 7 vs 8, Nothing"; Veil lens forecast | — |

## 4. Offsets

- **Skip spying.** Keep 1–2 spies on the Court (the default, free) and Sweep when your agent counter rises. A rival who guesses wrong is Exposed and hands you a Grievance (casus belli).
- **Push back on a spymaster.** Black Chamber turns their misses into Exposures; Grievances feed Concert and Alliance politics.
- **Skip magic.** No strain unless Battle Mages fight on your land. Close neighbours' Rifts for +1 Conquest. Sanctuary and the Ancient Wall ward. Horror targets are telegraphed; garrisoning is enough.
- **Against an all-in caster.** Their strain is public and their Rifts become your points. Fey Mist and Tempest are blind one-round guesses; a feint beats them.

## 5. Cuts and simplifications

- **Cut:** all spy dice, the five result bands (now three), passive Security, Black Chamber as a Reaction, Dossier posture reveal, "next battle" wording, relic Now/Order tags, Seed the Veil (stays cut), the global Veil track.
- **Kept small:** 4 operations, 1 per rival per round, 1 Security table.
- **Optional cut if testers struggle:** region Watch posts (Court only). That makes Incite and Sabotage pure base-Security reads.

## 6. Test targets (4 seats unless noted)

| Stat | Target |
|---|---|
| Operations per nation per game | 2–4 (subvert 8–12) |
| Success / Nothing / Exposed | 45–60% / 25–40% / 10–20% |
| Steal share of operations | under 40% |
| `watch_hit_rate`: an operation lands on a post with 1+ Watcher | 25–45% (lower means defence is pointless, higher means attack is pointless) |
| Sweeps per nation per game | 0.5–1.5 |
| Battle win rate with a Dossier vs a matched opponent without one | +5–12 points |
| Rifts per game | 1.5–3 |
| Rifts closed by a non-owner | 30–50% |
| Horror strikes that land on an ungarrisoned target | under 50% (the telegraph works) |
| Rite casts per nation (arcane plan / others) | 6–10 / 1–4; overchannel 15–30% |
| Failed rites and operations | under 10% |
| Intelligence VP per nation | 0.5–1 (subvert 3–5) |
| Relics invoked vs held | 35–55% invoked |

## 7. Risks and open questions

- **Court-only turtle.** Posting everyone at the Court may be safe enough that regions go unwatched. Then Sabotage and Incite dominate. Watch the op mix. If needed, raise region base Security to 2.
- **Exposed too harsh?** A Grievance plus −1 Renown plus a lost agent may scare the CPU off entirely. Tune the Exposed margin to −4 if ops fall under 2 per nation.
- **Hand vision is strong at 8 seats.** Several dossiers make one player an open book. Cap: a nation can hold dossiers on at most 2 rivals.
- **Rift Truce abuse.** A staging point next to a rival's core. The forced move home helps. Watch `rift_entries_by_rival_neighbour`.
- **CPU.** Attacker: Security = base + 2 × E[Watchers], from home-spy count (exact with a network) and last posts seen. Defender: posts by foreign-agent count × target value, seeded mixed strategy. A Dossier feeds the rival's hand into Brain's plan predictor (muster sites, Forced March).
- **Open:** whether army strength is hidden by default. Military decides. If it is public, network intel loses a third of its value, and I would add "their mages and Rite cards in hand".

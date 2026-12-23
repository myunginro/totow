# v2 Scoring, society and politics (simultaneous, no timing)

Builds on MERGED_v1 (Scoring, Society, Loyalty/Sway), round_flow §3.3–3.5 and `../simultaneous.md`. Confidence: high on structure, medium on numbers.

## 1. What simultaneity breaks or changes
1. **Catch-up is gone.** Initiative ("trailing first") is cut. Only the tie-break is left, so the Concert has to carry more weight.
2. **Projected VP becomes load-bearing.** It settles every tie, so it must be one frozen, public number per round.
3. **"First to…" rewards can tie** in the same resolve: Landfall, landmarks, wonder completion, and Patron with no incumbent.
4. **Sway is first-come.** v1's "sets its Lean if it has none" depends on who arrives first.
5. **Collisions on neutrals.** An annex and an attack can hit the same neutral in the same round.
6. **Mutual attacks.** If two nations attack each other in the same round, who was unprovoked? Who "declared war" for estate Complaints and Long Peace?
7. **Ministers.** The Diet is private, so `simultaneous.md`'s "two nations want the same Minister" never happens. That rule is cut.
8. **Round 18.** Offers made in round 18 can never be answered.
9. **Reading the reveal.** Many VP flip at once, so the reveal must say which VP is safe and which can be taken.
10. **4th Energy floor.** `simultaneous.md` restores the round-10 floor and cards.md cut it. One of them has to give.

## 2. Proposal

### 2.1 Standing and the tie ladder (high)
- **Standing** is projected VP at round start, frozen for the round and shown in the snapshot.
- **Tie ladder** for any contest of equal strength:
  1. The incumbent (owner, Patron or Lean) keeps it.
  2. Otherwise the lower Standing wins.
  3. Otherwise the nation with fewer regions wins.
  4. Otherwise nobody gets it and it stays as is.
- I propose this ladder for every domain. "Disputed" survives only as step 4.
- **Shared firsts.** A "first to" reward earned by several nations in one resolve goes in full to each: Landfall, landmark activation, and the first Intelligence success of each type. Each is about +1, so sharing them is cheap.
- **Wonder completed twice in one round.** The higher total Commission wins, then the tie ladder applies. The loser gets 40% back.
- **Wonder cap.** A third or later wonder scores 1 VP, not 3. This answers round_flow's flag.
- **Mutual war.** If both sides order attacks on each other in one resolve, neither is unprovoked: no Grievance and no weariness exemption, and both count as having declared war. If only one side attacked, the other is the victim.

### 2.2 VP budget (medium-high; numbers medium)
The structure is unchanged from MERGED_v1:

| Source (4 seats, per nation) | VP |
|---|---|
| Four Ledgers (own ≈8.5); Conquest keeps the 3-round hold | 18.5 |
| Ambition: +1 at 3 and +2 at 6 on your plan's Ledger | 2.5 |
| Realm: Dominion 8/11/14/18/22, plus +1 per Patron (max 2); declining great-power land counts | 3.4 |
| Petitions: 1 each, +1 with a Minister. **Now public** | 3.5 |
| Awards: 4 public, one per family, [3,1] | 4 |
| Intelligence: your first success per op type, max 2 (subvert max 5) | 0.75 |
| Debts: −1 per Debt card held at the end | −0.3 |
| **Total** | **≈29.3, ≈117 per table** (target 112–118) |

**Locked vs at-risk.** Every VP source shows as one of two bars:
- **Locked (solid):** Honours, Rifts closed, petitions met, Intelligence, Ambition.
- **At-risk (hatched):** conquests held, Commerce partners, relics, landmarks, Landfall, Patrons, Dominion, award leads.

Rivals plan against the hatched bars. That is the information a reaction-free round needs.

### 2.3 Reveal and end game (medium-high)
- **Reveal.** Each Standing chip ticks step by step (Claims, Influence, Battles, Upkeep). Each tick shows a VP delta and a one-line cause, e.g. "−2 Commerce: Embargo by Kessia".
- **Round 18.** Dispatches created in round 18 lapse, so no Honours term can be won then. Captures in rounds 16–18 only deny VP: they cannot meet the 3-round hold.
- **Final Session.** Scores in this order: petitions from Diet 15, Debts, Awards, Ledgers and Realm, then the ranking. It has no Audience, Laws, Minister or Concert.
- **Final ties.** Higher Renown, then lower round-18 Standing.
- **Last-round guessing is symmetric.** Security, Hold and patrols are all set in Plan, and nothing gets a "last word".

### 2.4 The Diet (high)
The Diet meets at rounds 3, 6, 9, 12 and 15, in a 90-second screen after Upkeep. Every pick is secret and all are revealed together. Agendas, Laws and Disaffection resolve automatically before the screen opens. Only the Concert vote touches other nations.

**The picks:**
- **Champion.** Champion 1 of the 2 estates that come forward (or both, for 2 Renown). Take its Gift (or Retire, max 1) and its Petition.
- **Minister.** From Diet 6, appoint an estate at Support 5 (or Support 4 with Early Minister, 2 Renown). One seat.
- **Queued choices.** Answer any "at the next Diet" choices, such as Feudal Levy.
- **Concert vote** (§2.6).

**Rules:**
- **Petitions and Support are public**, so rivals can deny "win a battle". Petitions are checked on the end-of-Resolve state.
- **Delivery petitions** take goods in the Home step. The plan validator blocks selling those same goods.
- **4th Energy** (medium):
  - It comes from your first Minister, from Diet 6.
  - **Caretaker:** at Diet 12 or 15, a nation with no Minister may name its highest-Support estate Caretaker. The Caretaker gives the 4th Energy but no Minister power.
  - So a 3-Energy nation is stuck for at most rounds 7–12. It is a real decision, with a floor.

### 2.5 Grip, unrest, Sway (medium-high)
- **Grip** = 1, +2 if an army is present after Movement, +1 if next to the capital.
- **Pull** = the Lean nation's Influence + 1.
- **Unrest.** At the Realm beat, a region in Unrest defects if Pull is greater than Grip. Otherwise it riots.
- **New:** a region that changed hands this round cannot defect.

**Foreign region tug-of-war (Influence step).** Each region has one Lean and Influence 0–3.
1. Sum each nation's pushes on the region: Sway +1 (+2 with 2 Gold), a successful Incite +1. The owner's Calm cards and rites push for "no Lean".
2. The top pusher's **net** is its total minus the second-highest total.
3. If the top pusher is the current Lean, Influence rises by the net (max 3). Otherwise it falls by the net.
4. If Influence falls below 0, the Lean flips to the top pusher, which keeps the remainder. If the owner wins the push, the Lean is cleared instead.
5. Ties change nothing.

**Neutrals (city-states, kingdoms, declining great powers):**
- **Sway** gives you +1 relations (+2 with 2 Gold) and gives the current Patron −1.
- **Patron** is the nation with the highest relations, at least 6, after the Influence step. The tie ladder applies, so the incumbent holds a tie.
- **Annex** is legal only if you were Patron at relations 8+ for 3 straight round starts *and* are still Patron after this round's Influence step. Rivals can block an annex by Swaying in the same round, which is a pure guess.
- An army ordered against a neutral annexed this round stops at the border. Its order fails and is refunded.

### 2.6 The Concert of Powers (medium)
At the Diets of rounds 6, 9, 12 and 15, if the Standing leader is 5 or more ahead of second, the Concert votes **Censure** on the leader.
- **Voting.** Each nation secretly votes Aye, Nay or Abstain. A vote's weight is 1 + Renown spent (0–3). Renown is spent whether the motion passes or not.
- The leader always votes Nay.
- The motion passes if Aye is greater than Nay. A tie fails.
- **Censure effect until the next Diet:**
  - Every nation holds a **Balance** casus belli against the leader. A Balance war gives no Grievance and cannot cede the leader's capital.
  - Operations against the leader are 1 easier.
- **Why a vote.** At 4 seats, three free Ayes (3) lose to a leader spending 3 Renown (4). So a rival must pay, and each hopes another will. An ally can vote Nay. This is the "Diet votes" layer and a real Renown sink. Ties fail, so nobody acts first.
- **Full game: Motions.** When no nation leads by 5, a Motion drawn one Diet ahead is voted instead, lasting to the next Diet, worth 0 VP. The options are:
  - Freedom of the Seas (no Blockades)
  - Arms Limitation (musters +1 Gold)
  - Free Ports (routes +1 Gold)
  - Colonial Conference (voyages −1 Gold)
  - Neutrality of a named city-state (it cannot be attacked)
  - Public Works (+1 per Commission)

  Each favours some plans, so votes split along plan lines.
- **Catch-up that stays:** the tie ladder, Last Bastion, two-front relief, the alliance break at 1st and 2nd, and no gifting.

### 2.7 Renown (medium)
- Cap 10. It is earned and lost as in round_flow §3.8.
- **Spends:**
  - Champion both: 2
  - Early Minister: 2
  - Concert votes: 1–3
  - Summit: 2 (mutual Summits stack)
  - Rally: 2
  - Scandal: 3
- Target: 9–13 earned per nation per game.

## 3. Interfaces
- **Round flow / engine:**
  - Needs a frozen `standing()`, the Concert inside the 90-second Diet, per-step reveal deltas, and round-18 dispatches lapsing.
  - I give the tie ladder and the Final Session order.
- **Growth/map:**
  - Landfall becomes a shared first.
  - The tug-of-war replaces "cancel one for one".
  - A region cannot defect on the round it is captured.
  - I give Grip and Pull, and great-power land counted toward Dominion.
- **Military:**
  - The mutual-war rule.
  - The Balance casus belli now comes from a vote.
  - The army stop against an annexed neutral.
  - No Honours in round 18.
  - All war VP is routed through `rules.vp`.
- **Economy/build:**
  - Wonder contests decided by Commission.
  - The third wonder scores 1.
  - Deliver-vs-sell validation.
- **Arcane/intrigue:**
  - Incite counts as a push.
  - Operations are −1 difficulty against a Censured nation.
  - Shared firsts.
- **Cards:** Ministers from Diet 6, Caretaker at Diet 12 and 15, and "next Diet" costs queued as Agenda entries.
- **Nations:** Novgara gets 3 estates forward and may champion 2.

## 4. Offsets

| Mechanic | Skip it | Push back on an all-in rival |
|---|---|---|
| Petitions | Lose ≈3.5 VP; Champion and Laws hold Support | Public petitions: refuse the battle they need |
| Minister / 4th Energy | Caretaker at 12; zero-cost and Retain cards | — |
| Sway / Lean | Army (+2 Grip) and Calm | One counter-push wins on net; a tie holds |
| Patron race | Only +1 Realm each | Each Sway costs the Patron 1; block annexes the same round |
| Concert | Abstaining is free | Censure gives a Balance casus belli and easier operations |
| Leading | Stay under 5 ahead, keep an ally, bank 3 Renown | — |

## 5. Cuts
- **Cut outright:**
  - the same-Minister contest
  - "Lean if none"
  - neutral "cancel one for one"
  - the round-10 Energy floor (replaced by Caretaker)
  - initiative and its HUD numerals
- **Full game only:** Motions, the second Minister seat, Laws. The Standard game uses Censure only.
- No new VP sources.

## 6. Test targets

| Stat | Target |
|---|---|
| Total VP at 4 seats; own Ledger + Ambition share | 112–118; 32–38% |
| Plan win rate | 0.85–1.15× of fair share |
| Censure: triggered per game; passes when triggered | 1–3; 40–70% |
| Concert Renown spent per nation per game | 1–3 |
| Round-12 leader wins (4 seats) | 45–60% |
| Winner within 4 VP of second | ≥50% of games |
| Last place has ≥60% of winner's VP | ≥80% of games |
| Lead changes after round 6 | 2–4 |
| Standing tie-breaks per round (6 seats) | ≤1.5 |
| Minister by round 9; Caretakers | 60–80%; 10–25% |
| Petitions met | 55–70% |
| Defections; Lean flips per game | 1–2; 4–8 |
| Patron changes; annexes blocked | 2–5; 0.3–1 |
| Shared firsts per game; mutual wars | <1; <25% of wars |
| Diet screen median (humans) | ≤70 s |

New stats: `standing_tiebreaks`, `censure_triggered/passed`, `concert_renown`, `lean_flips`, `annex_blocked`, `shared_firsts`, `mutual_wars`, `caretakers`, `vp_<source>_<plan>`, `vp_locked_share`.

**CPU behaviour:**
- **Pushes.** Assume each rival repeats last round's pushes at the capacity the snapshot shows. Push only where the expected net is +1 or more.
- **Concert, non-leader.** Vote Aye. Spend Renown only from what is left after reserving 2 for the Diet and 3 for Scandal, and only if the expected Aye total is no more than the leader's Renown + 1.
- **Concert, leader.** Spend up to 3 if the lead is under 10.
- **Rivals' public petitions** add denial weights.
- **Diet.** Score petitions by feasibility on the projected state, as in v1.

## 7. Risks and open questions
1. **Censure at 7–8 seats.** Free Ayes swamp the leader. Fallback: cap free votes at 3 per side.
2. **"Park in second"** to stay under the 5-VP line. Watch humans and the CPU.
3. **Caretaker becoming a flat step.** If more than 90% of nations have 4 Energy by round 13, allow it only at Diet 15.
4. **Public petitions too easy to deny.** Watch for petitions met below 50%.
5. **Tug-of-war readability.** It needs a Lean flag, Influence pips and a net-push arrow on reveal.
6. **Open:** do the other domains accept the tie ladder over "Disputed" for claims?

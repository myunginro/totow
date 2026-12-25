# Open diplomacy 2: the systems designer — "The estates are the price list"

*Desk review only. Nothing here has been played or simulated, and every number is a first guess.*

## 1. Verdict

It beats Envoys on emergence per rule. Envoys needed a leverage formula, a value table and a generator to make deals asymmetric. Here **estate reactions are the subjective value table**: a cession hurts Aurebor's Nobility and Great Houses and barely touches Qolla. That was my Envoy review's biggest fix, and here it comes free.

As briefed, though, it is **permissive, not emergent**:
- Two spoke hooks are wrong.
- War score and the Merchants' and Army's hates still need a war *state*.
- Nothing stops a countdown stab-fest.

It doesn't replace the Grievance ledger: Grievances are the per-nation memory, and the radar is the global summary.

## 2. Open war

**A war state survives without a button.** The first harmful act between two nations (attacking, occupying, blockading or cutting a route) opens a **conflict**. A conflict carries war score. It ends through End war, or after 3 rounds with no harm.

**Is the cost enough?** Mostly yes:
- Defender advantage is already in v4 (Holding, height, walls and garrisons, capped at 3), and it is fine.
- Distance upkeep makes rivalries local, which is good emergence: neighbours fight and distant nations trade.

**It fails in the countdown.** Reputation has no future there, so expect round 13 to be a blind stab by everyone. Section 6 fixes this.

**Turtling** matters less than the **invisible stab** (simultaneous reveal, fog, no declaration). Rule: **armies within 2 mini-hexes of your border are always in your sight.** The tell is the diplomacy.

**Supply.** Distance counts territories from *Home*: your land plus any Open-border partner's.

| Distance | Extra cost at Upkeep |
| --- | --- |
| 0–1 | None |
| 2 | +1 Gold per army |
| 3+ | +2 Gold per army, and double Grain |

Your rail counts as distance 1, and a Quartermaster ignores one step. That makes Open border a real military concession.

## 3. The radar

There are four spokes, each 0–5. Rules fire **only at 0–1 or 4–5**, as with estate favour; the middle is character.

| Spoke | Moves | At 4–5 | At 0–1 |
| --- | --- | --- | --- |
| **Aggression** | +1 per conflict opened without a Grievance; −1 per 3 quiet rounds | Garrisons bordering you get +1 Militia against you | The Army loses 1 favour at each neglect check |
| **Faithfulness** | Starts at 3; +1 per treaty kept; −2 per treaty broken | CPUs accept your deals more readily | Breaking a treaty with you costs no Faithfulness |
| **Commerce** | Routes you send or receive ÷ 2 (derived) | Routes into you pay their sender +1 Gold, so rivals want you alive | No hook |
| **Veil** | Rites cast minus Rifts closed, over 4 rounds (derived) | Clergy −1 favour; anyone may enter your land to close a Rift | No hook |

**Cuts:**
- **Ambition.** "Attacking you costs no reputation" is a leader brake in disguise: whatever Ambition measures tracks the leader.
- **Rationality.** No deed measures it.
- **Renown** merges into Faithfulness, which breaks ties and carries Pariah at 0.
- **Region-by-region reputation** is bookkeeping across about 60 territories. A tooltip line such as "taken from Qolla, round 6" is enough.

**Scoring.** Secret plan objectives are worth 2 points each, and shapes beat single spokes:
- *Honourable Warlord:* Aggression 4+ and Faithfulness 4+.
- *Merchant Prince:* the most Commerce.

**Phone.** Each nation in the relations row gets a diamond thumbnail with its extreme spokes lit. Tapping it gives one line per spoke, such as "Aggression 4: your garrisons +1 against them".

## 4. The deal table

**Yes or no is enough** if each side may list up to two terms.

**Terms:**
- Merge Gold, Materiel and Fuel into one **Goods** term, which also covers Grain and Luxuries.
- Add **Forgive a Grievance**, the ledger's currency.
- Cut alliances and embargoes: joint wars emerge from a common enemy plus Open border.
- Goods go into escrow when a deal is accepted.

**Collusion.** Gifted land never scores Conquest, and its Realm points wait 3 rounds. Goods to any one nation are capped at 4 a round. The estates are the main brake: the kingmaker sees the Nobility cost before sending.

**Countdown.** Only End war and Non-aggression may be signed.

**Territory and war score.** In a conflict, the minimap greys out everything except land the receiver occupies, up to net war score ÷ 3 territories (a capital needs 8). Each greyed territory says why.

A cession is a Claim done at signing, at no war score cost. The loser cedes to stop the bleeding before the leader spends score on Claims anyway.

## 5. Estate and people reactions

This is the best part, if reactions are **deterministic, read from public likes and hates, and shown for both sides**. Proposers need the recipient's chips to craft takeable deals. Show the chips, never anyone's favour levels.

- **Cede land:** Nobility −1 (and Great Houses −1 for Aurebor).
- **End war while ahead:** Army −1. While behind: Workers +1.
- **Open border with a trade partner:** Merchants +1.
- **Goods out while Grain is short:** Workers −1.
- **Non-aggression:** Crown +1, only for terms of 4+ rounds, or friends farm it.

**People.** Ceding a territory of 4+ people outside a conflict puts Disorder in *your* deck. More people effects would be noise.

## 6. Treaties

A treaty is a deal term with a duration. It sits on the relations row as an icon with a counter; **cards would only dilute the deck**.

Breaking one costs:
- −2 Faithfulness;
- a Grievance for the victim;
- **+3 war score to the victim.**

The war score is the concrete X. It prices the peace and still converts to land or reparations in the countdown, when reputation is worthless.

## 7. Alternatives

**Posted terms.** Each nation shows up to three public standing offers ("Open border for 1 Gold a round"), and anyone may accept one instantly. It suits CPUs, needs no live waiting, and the price sheet becomes character.

**Ask-first.** The proposer names what they want, and the recipient names the price.

## 8. My version

1. **Conflict.** Harm opens a conflict, which carries war score. It ends through End war or after 3 quiet rounds. Border armies are always visible.
2. **Supply.** Use the table in section 2.
3. **Radar.** Aggression, Faithfulness (which absorbs Renown), Commerce and Veil, each 0–5. Hooks fire only at the extremes, and only objectives score it.
4. **Memory.** The Grievance ledger, 0–3 per pair. An unprovoked conflict gives the victim a Grievance and the attacker +1 Aggression.
5. **Deals.**
   - One offer per pair per round, and two outgoing per nation.
   - Up to two terms a side: Goods, Territory, Non-aggression (N rounds), Open border (N rounds), Forgive, End war.
   - The answer is yes or no before Plan ends, and silence means no.
   - Escrow applies, and deals execute in the Diplomacy step.
6. **Reactions.** Both sides' chips are shown before sending and before answering.
7. **Land.** Use the rules in section 4.
8. **Countdown.** Only End war and Non-aggression.
9. **Breaking a treaty.** −2 Faithfulness, a Grievance, and +3 war score to the victim.

## Five-line verdict

1. It beats Envoys, because estate reactions give subjective deal values for free; it is emergent only once the spoke hooks are fixed.
2. Open war still needs a "conflict" state, plus border sight against invisible stabs.
3. Keep four spokes, firing only at the extremes; cut Ambition, a disguised leader brake, and fold Renown into Faithfulness.
4. Yes or no with two terms a side is enough: one Goods term, add Forgive, use escrow, and allow only peace in the countdown.
5. A broken treaty hands the victim +3 war score, the one cost that bites when reputation stops mattering.

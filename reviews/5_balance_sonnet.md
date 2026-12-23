# Balance review: Twilight of the Old World

## Who I am
A competitive multiplayer balance analyst who hunts dominant lines, kingmaking, dead seats and broken clocks.

## Verdict
The skeleton is strong, but the game being simulated does not score like the game in the rulebook, so the race and countdown have never been tested. Trade is ahead because its points are early, uncontested and stack with everything else, while war's points are late, capped and cannot be earned at all once the countdown starts. Fix scoring before tuning any nation.

**Evidence note.** I ran 24 four-player and 8 eight-player CPU games on a scratch copy. Samples are small and CPU skill is imperfect.

| Plan | VP, 4p | Win share vs fair, 4p | VP, 8p | Win share vs fair, 8p |
| --- | --- | --- | --- | --- |
| Trade | 35.7 | 1.47x | 31.8 | 2.0x |
| War | 29.6 | 0.96x | 25.3 | 0.8x |
| Explore | 26.8 | 1.0x | 22.2 | 0.57x |
| Build | 24.7 | 0.71x | 24.7 | 0.89x |

## Strengths
- **Simultaneous rounds** make 8 players in 2 hours plausible and remove seat-order advantage.
- **Visible odds with a ±3 edge cap** reward setup and keep upsets possible.
- **Draft skip priced by deck size** is a clean, self-balancing deck brake.
- **The finite Veil Reserve** is an excellent shared clock and FFA tension source.
- **Land changes hands only by peace**, plus Last Bastion, prevents early elimination.
- **A runaway is not automatic:** the round-12 leader won 11 of 24 games at 4p and 3 of 8 at 8p.

## Clunky
- **The race never fires.** Awards, Development and Dominion are added only in `final_scoring()`, about 45% of all VP (12.8 of 28.7 at 4p). The target check cannot see them. The rulebook says points are live, with a target of 30/28; `rules.gd` defaults to 42; `V3_STATUS.md` says 40/36. Every game runs to round 24.
- **Code and rulebook score different games.** Enhancement VP (hits its cap of 4 for nearly everyone) and Development VP are not in the rulebook. I found no Ambition scoring in `core/`. Dominion thresholds differ (12/15/18/22/26 against 10/15/20/26/32). Code samples 4–6 partly hidden awards; the rulebook says four public ones.
- **"Max 24 ÷ players" for Conquest** does not say whether it caps territories or points. At 8p that is the difference between 6 VP and 3.

## Too complex
- **Scoring:** nine-plus sources, live versus hatched, awards and caps that shift with player count. A player cannot tell what wins.
- **War as a VP route:** declare, fight, occupy, earn war score, negotiate, cede, hold 3 rounds, keep it from rebelling. A trade route is one card play.
- **Peace talks:** four timed steps inside a simultaneous round. With 8 players, one pair stalls six others.

## Too simple
- **Trade.** A route needs no consent, opens with one region action and scores +2 to a nation. Three kingdom routes and two nation routes reach the Commerce cap of 7, about a quarter of the target, plus up to 3 Ambition. The counters (war, blockade, an Embargo card you must draw) are all expensive or random. The partner is even paid for it.
- **Gold converts to wonders** at 3 per Works, so trade out-builds builders: in my 4p runs Trade took 3.7 wonder VP and Build 2.9.
- **Explore** scoring is mostly luck: relics, landmarks and coast majorities after random landings. This is the likeliest dead seat.
- **Border disputes and alliances** effectively do not exist, so two of the main FFA diplomacy levers are idle.

## Poorly integrated
- **Countdown against hold timers.** Conquest needs 3 full rounds held and concessions need 4. Land ceded after the trigger is worth 0, so war switches off exactly when the table most needs to stop the leader.
- **Last-round swings.** Commerce counts routes "paying at the end". A final-round declaration and blockade removes several VP with no reply, and weariness, Grievances and −2 Renown no longer matter. This is the biggest kingmaking lever.
- **Collusion.** Honours are +2 VP per term, twice a game, and cession needs only war score, which an unopposed occupation generates. Two players can stage a war and feed one of them.
- **Summits.** Recognition is 2 VP handed out by vote, with Renown buying up to 3 extra votes. At 8p, eliminated-in-practice players decide it. CPU code also auto-targets the leader with Sanctions, which the rulebook says is elected, so sims understate human politics.
- **Unique mechanics proposal.** Its Mari Dorion (horse clans), Sirepis and Dyspek do not match the rulebook's versions, and the rulebook lists 16 nations against the proposal's 18.

### Proposed nation mechanics

| Watch | Nation | Why |
| --- | --- | --- |
| Too strong | Savona | Free hidden bonus each round, warship income, peaceful conversion, hidden votes, on a trade plan |
| Too strong | Qolla | Freight gold, Works, free movement, paid contracts that also give +1 edge and sight |
| Snowball | Delavresse | Wins make troops better and cheaper; a 1-in-6 coup is variance, not a counter |
| Degenerate | Gyomori | Waste stops mattering near the end, so every Spire overworks in the last 3 rounds |
| Lopsided choice | Adrora | A free power-8 Thunder Cannon against a +1 Works Loom |
| Likely dead | Haus loans | A sensible human never borrows at +50% over 3 rounds, except to feed the lender |
| Likely weak | Mari Dorion scouts | 3 Gold to give a rival a battle edge |
| Likely weak | Ascended | Giving up a veteran general is a steep price in a game where war already lags |

## Top 7 suggestions
1. **One score function, all sources live.** Call it every Standings, and print a per-source breakdown from `batch.gd`. Then set the target so the countdown triggers at a median of round 18–20 with fewer than 10% of games reaching round 24. Do not guess 30 or 42 first.
2. **Delete Enhancement VP and Development VP.** They are about 8 near-automatic points. Keep Grandeur's visible tier-3 and City scoring.
3. **Cut trade's ceiling:** nation route +1 (from +2), only one scoring route per partner, Commerce cap 5, wonders at 4 Gold per Works. Target: no plan above 1.25x or below 0.8x fair share over 500 games.
4. **Make war pay on time.** Cession scores 2 VP at signing, lost if the land is lost. Add +1 per decisive battle against a nation, max 3, once per opponent.
5. **Harden the endgame.** A route counts if it paid in 2 of the last 3 Ledgers. No VP measures at Summits during the countdown. Honours and cession VP require at least one fought battle between the two sides.
6. **Give Explore a deterministic track:** +1 VP per first landing (max 3) and +1 per 2 Charts (max 3).
7. **Catch-up without a leader brake** (respecting that decision): the bottom third by Standing get a fourth draft card and a public contract worth 2 VP, such as closing a Rift or breaking a blockade. This gives trailing seats a goal other than kingmaking.

Build unique mechanics only after 1–5, four at a time, and reject any nation outside 0.8–1.25x.

## One bold idea
**Claim the Century.** Reaching the target does not start a neutral timer; it makes you the Claimant. Your plan and point breakdown are published, and for 3 rounds every other nation may pick one of your revocable sources (a route, a territory, an award) as a public Challenge: take it from you and score 2 VP yourself. War on the Claimant needs no casus belli. If you still lead after 3 rounds you win outright. Trailing players get a reason to act for themselves, the final rounds become a siege everyone can read, and a trade leader has to defend what they were previously given for free.

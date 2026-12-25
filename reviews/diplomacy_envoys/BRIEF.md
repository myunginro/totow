# Brief: Envoys, a diplomatic corps, and generated terms

The designer's newest idea. Treat it as a spitball, not a decision, and say plainly if it's bad. Earlier attempts, which you may skim:
- `reviews/diplomacy_woven/`
- `reviews/diplomacy_terms/`
- `reviews/diplomacy_fresh/`, six from-scratch designs, most converging on a Grievance ledger.

Read `context/docs/rulebook_v4.md` in full before you start.

## The designer's words
> "I like the card driven direction, but I still like war score as a progress tracker for war and how terms are decided. Ambassadors and diplomats are something you develop, and when you then need to make deals, each side gets to present terms from a generated set of 3 choices that favor things like resources, or land, or something else (other diplomatic commitments, maybe). How good your own terms get to be is determined by how strong a diplomatic corps you have, while also much more strongly driven by your board state and what you're negotiating over. Either both sides pick terms and then see if they agree, or one side proposes terms for both."

## Fixed (not up for debate)
- War score stays. It tracks progress in a war and sets the price of peace.
- Claim is an army order that takes occupied land.
- Grievances are tracked state.
- Spying runs through Dispatch cards.
- Renown stays.
- There is no freeform offer menu.

## Draft to test

**1. The Envoy card.**
- Every nation starts with 1 Envoy. It costs 1 Energy and can be upgraded, for example to cost 0.
- Playing it at a rival opens a negotiation.
- At most 1 negotiation per pair at a time.

**2. Diplomatic corps rank, 0–3.** Rank comes from:
- a Chancery development (in a town or the Capital);
- an estate reward (Crown or Merchants);
- rare Dispatch picks or relics.

Each rank improves the process, never the numbers:
- Rank 1: see 4 bundles instead of 3.
- Rank 2: one reroll per negotiation.
- Rank 3: nudge one line of a bundle by one step.

**3. Leverage**, worked out per side from the board. The corps never adds to it.
- In war: (your war score − theirs) ÷ 2.
- +1 if you hold a Grievance against them.
- +1 if more than half their route income runs to or through you.
- −1 at Renown 2 or less.

**4. Bundles.**
- The game generates 3 bundles, each themed: Resources, Land or Commitments.
- Each bundle lists what each side gives. Its net value tilts toward the proposer by about 2 value points per point of net leverage.
- Rough value table:

| Item | Value |
|---|---|
| 1 Gold or 1 good | 1 |
| Occupied territory | 4 + its people |
| Oath (no attack for N rounds) | 3 |
| Trade Charter (route safety, no transit fee) | 2 |
| Banner (passage, joining a war) | 3 |
| Writ (pay X over N rounds) | X |
| Forgive a Grievance | 2 |
| Withdraw armies | 2 |
| Embargo a third party | 2 |

- Land appears only in war, and only territory you occupy, up to war score.

**5. Resolution: propose and counter once.**
- The proposer picks a bundle and sends it.
- The recipient accepts, rejects, or counters with one pick from their own draw.
- The counter is final: accept or walk away.
- The alternative to evaluate: both sides pick at once, and the deal goes through only if they match.

**6. Commitments made in a deal are recorded.** Breaking one gives a Grievance to the victim and costs 2 Renown.

**7. A small capped Send** (goods or Gold along a border or route) stays for side deals.

**8. Peace** is a negotiation where war score dominates leverage. Either side can open it.

## Answer these
1. **Verdict.** Better than the Grievance-ledger direction, the Terms and the v4 offer screen? Does it make diplomacy feel woven into the game or bolted on?
2. **Generated versus free choice.** What deals become impossible? Is the loss worth it?
3. **Snowball.** Does the leader get the best deals? Is the corps the right size?
4. **Propose-and-counter versus simultaneous match**, and how either fits simultaneous Plan timing. How many rounds does one deal take?
5. **The leverage formula and value table.** What's wrong, and what's missing? Collusion: friends accepting bad bundles to move land or goods. Envoy spam. Staged wars to build war score.
6. **Card and deck fit, and corps progression.** Is a Chancery development the right home?
7. **UX** on a phone-sized clock. **AI opponents:** can CPUs play it?
8. **Your concrete version.** Exact rules, at most a page.

Write 1,000–1,300 words to `reviews/diplomacy_envoys/<n>_<role>.md`. This is a desk review only; say so. Be blunt and not sycophantic. Finish with a five-line verdict.

# Cross-review: Economy v2

I read round_engine, cards, military, growth_map, scoring_society, arcane_intrigue and nations against my economy.md. For each conflict: the two positions, the winner and why, and the rule text I'd sign off on.

## Hot spots

**1. Tie ladder.** round_engine's Underdog ladder (lower Standing, then fewer regions, then stand-off) vs scoring's ladder (incumbent first, then the same steps).
- These don't really conflict. Scoring's ladder is a superset: incumbency only applies where something has a holder (Patron, Lean, owner).
- My contests have no incumbent: route berths can't be outbid once held, and a wonder is either finished or not.
- **Winner: scoring's ladder, used everywhere.**
- **Sign-off:** "Ties: the incumbent keeps it; else lower Standing; else fewer regions; else nobody, and everyone is refunded as a failed order."

**2. Land claims.** A Works bid (round_engine, nations) vs a territory split with claim strength (growth).
- **Winner: growth.** From the economy side, a Works bid lets builders, who have the most Works, buy the frontier. It also burns Works that should go into buildings, and "bid high on everything that matters" is a dominant blind-auction habit.
- Growth's split has these strengths:
  - you pay only for what you win;
  - its strength sources are public (adjacency, Charts, Escort);
  - the one hidden lever is Land Grant.
- That is readable and still a guess about *who* claims.
- **Concession:** if the bid model wins anyway, I accept round_engine's rule that lost-bid Works → Gold at 3:1, the same rate as unspent Works.
- Nations' "discounts must not lower Claim" holds under both models.

**3a. Market price.** A single clearing price (mine) vs the snapshot price, then the price moves (round_engine, cards).
- **Winner: clearing price.** This is the one hot spot where I won't concede.
- At the snapshot price, a visible spike is a riskless sale for every seat. Speculation becomes riskless arbitrage: buy at a price you already know, with no spread.
- That is a dominant safe plan, and an "act before you see" advantage handed to whoever reads the snapshot. In effect it is a limit order with the limit printed for free.
- With a clearing price, the crowd is the risk, which is what simultaneous play should create. It stays readable:
  - integer prices;
  - at most ±2 a round;
  - a public depth ladder;
  - the Ledger preview shows the range P−2…P+2 instead of one number.
- **Sign-off:** "All buy and sell orders of a good net out. Net beyond 1× or 2× seats moves the price 1 or 2 against the net, *before* anyone trades. Everyone trades at that one price; buyers pay +1."
- Trade Fair, Speculation and Ship trade at the clearing price.
- Speculation: "buy with no spread, or sell at +1; Retain". It keeps cards' cost of 1.

**3b. Step order.** **Winner: round_engine's 0–7.**
- Market is step 7, the Ledger runs in Upkeep after it, and Covert (step 4) runs before Market.
- I adopt arcane's rule: "Sell orders are trimmed to the stock left after Steal; a trim is not a failed order."
- Cards' Desk step D is fine for the economy.

**4. War and routes.** Military cuts routes at the War beat; round_engine starts war at the next round's step 0; mine cut them "at the step war begins".
- **Sign-off:** "A route between two nations pays nothing in any Ledger where they are at war."
- That follows whichever declaration timing military and round_engine settle on.
- Occupation-not-annexation (military): occupied regions are Ravaged, and Pillage takes the Ledger output. That fits my Ledger with no changes.

**5. Intel: are stocks public?** round_engine makes Gold and goods public in the snapshot; arcane lists them as Network intel.
- **Winner: round_engine.** Predicting the market needs public stocks, and so does reading a wonder race.
- Arcane's Network keeps the exact army strengths and mages.

**8. Scoring banking.** My proposal banks Grandeur when built and Commerce after 3 rounds; scoring keeps both live (hatched, at-risk).
- **Partial concession.** Military's occupation-not-annexation means land changes hands only by Cede, so a builder's tier-3 regions and Cities are already hard to take. **I drop Grandeur banking.**
- **Commerce must still bank.** A round-18 Embargo is free, cannot be answered and costs the embargoer nothing, because route income after round 18 is worthless.
  - Every rival of a trader can play it in the last Plan.
  - That is a dominant last-round move, not a symmetric guess.
- **Sign-off:** "A route held 3 straight Ledgers locks its Commerce point(s). An Embargo or war breaks future income, not locked points."
  - Fallback if scoring refuses: no Embargo may be declared after round 15.

**10. Gold from own cards: credited at queue or at Home?**
- **Winner: round_engine's plan ledger.**
- Your own yields (Gold, Works, goods from Harvest) are previewed and spendable later in the same Plan, and applied in Home.
- Costs are escrowed at Lock, and Steal takes only unescrowed stock.
- This gives nations' "credit at queue" behaviour without a second rule.

## Other conflicts

- **Wonders.** Scoring has a 40% refund and the 3rd wonder scoring 1 VP; round_engine resolves completion at Claims with "overpaid above cost" as the Stake; mine had a 50% refund with a redirect dispatch and a hard cap of 2.
  - I concede all three. The redirect dispatch was a step too many, and a 3rd wonder for 1 VP keeps denial possible.
  - **Sign-off:** "Two completions in one round: higher Commission overpaid wins, then the tie ladder. Losers get 40% of what they committed back, as the wonder's material goods (excess over the warehouse as Gold). A nation's 3rd+ wonder scores 1."
- **Charter's route to a rival** (cards: an offer the rival accepts by dispatch) vs my no-consent route with Embargo as the veto.
  - **I hold.** Commerce counts only the opener's routes, and the partner gains 1 Gold + 1 good. Consent therefore adds a dispatch and a one-round delay just to give a veto that Embargo already gives.
  - **Sign-off:** "Charter: +1 route slot permanently; open 1 route with no Energy (Trade-face rules)."
- **Nations.** Kesselmark's +1 is a seller's bonus on top of the clearing price, not a price move. Vantaro's interest comes after the Market, and the Gold cap is applied at the end of Ledger. Novgara's Kontor works with the Glut rule. All agreed.
- **Growth.** Settle paid in this turn's Works; minority holdings work at level 0; new land counts double for admin. All agreed.
- **Scoring.** Delivery petitions take goods in Home, and the validator blocks selling them. Agreed.

## Timing reintroduced elsewhere (flags)

1. **The snapshot-price market** (round_engine §2.2 step 7, cards #9 and #11): trading at a known price is a limit order in disguise. Fix as in 3a.
2. **A free Embargo in round 18:** an unanswerable last word. Fix as in hot spot 8.
3. **Military fallback "a declaration with a casus belli may cross the same round"** brings back the blind ambush that the ultimatum removed. Use it only if the sim shows war below 1.0×.
4. **Cards' Desk draws** resolve mid-Plan from your own stream. That is fine: they are private and can't be seen by rivals.

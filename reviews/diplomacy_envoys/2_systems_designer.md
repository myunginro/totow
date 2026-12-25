# Envoys 2: the systems designer — "Leverage is the whole design"

*Desk review only. Nothing here has been played or simulated.*

## 1. Verdict

The idea is good, but the draft puts the weight in the wrong place. The design is the leverage line, and that line is thin. Outside war, leverage runs from −1 to +2. A tilted bundle with no threat behind it gets rejected, because walking away costs nothing. An even bundle gives nobody a reason to deal. So peacetime diplomacy becomes a vending machine, which is the bolted-on failure.

It beats the v4 offer screen (speed, phone, CPUs) and Terms (no six-note row). It partners the Grievance ledger rather than rivalling it: Grievances sit inside it as leverage and currency. It is woven only if bundle contents come from the board (surpluses, shortages, estate objectives, routes, occupied land) and results feed back. With a flat value table it is bolted on.

## 2. Generated versus free choice

Lost: exact swaps, three-way deals, "join my war against *that* nation", custom pacts. The first is fatal: diplomacy starts with wanting something. The fix is cheap: **the proposer names the Ask** (one item), and the game generates three prices for it. With that, the other losses are worth it. Without it, players reroll until something acceptable appears, which is a menu with extra steps.

## 3. Snowball

Yes, the leader gets the best deals, no worse than v4 if net leverage is **capped at ±4**. The organic check: a middle nation the leader's routes cross gains leverage over it. The corps is right-sized because it changes process, not numbers, but rank 1 alone is too weak for a development slot (section 6).

## 4. Propose-and-counter versus simultaneous match

Simultaneous match as written is broken: each draw tilts toward its owner, so matches are rare luck. A workable variant: one shared draw, each side marks every bundle it would accept, and the game signs the mutual mark tilted most toward the side with leverage. Good for CPUs.

For people, use **propose-and-counter inside one Plan**, generated against the start-of-round board; silence is rejection; execution in the Diplomacy step, before battles. One deal, one round, about three taps a side, with an interrupting notification on a 2-minute timer.

## 5. What's wrong with leverage and the value table

**Leverage:**
- **Peacetime threat is missing:** your army at their border with none of theirs at yours is the core leverage of the genre.
- **÷2 is too steep:** occupation adds +1 per territory per round, so gaps of 10+ come fast. Use ÷3.
- **Routes:** count income you could cut (crossing or ending in your land).
- **Renown −1 overlaps Pariah;** make it relative.
- **Separate formulas:** war score alone in war, board alone in peace.

**Values:**
- **One shared table makes every deal zero-sum,** so peacetime deals never happen. Values must be **subjective per side**: a good held at over twice your need is worth 0.5, one you lack 1.5. The ledger already forecasts shortages. Biggest single fix.
- **Land is underpriced:** a point costs about 5–6 Gold at the Market, so 3 + people + 5 per point.
- **Oath** scales with the threat removed; **Embargo** costs the giver its lost route income.
- **Missing items:** Honours (peace only), border disputes, returning a captured merchant, Spare developments.

**Exploits:**
- **Collusion:** no bundle may tilt over 1 point toward the *lower*-leverage side, so gifts go through the capped Send.
- **Staged wars** are the real hole: a friend leaves land undefended, you occupy it, and you collect war score and Conquest. Keep v4's two-battle rule, and **give war score for occupation only on territory taken in a battle against at least 2 defenders.**
- **Envoy spam** is harmless at one negotiation per pair per round; public openings breed free paranoia.

**Claim collides with land bundles.** If Claim already takes occupied land, land in a peace bundle adds nothing. **Make Claim spend war score:** 3 for a territory, 8 for a capital. Then war score is the currency of conquest, and the land lines in a peace bundle are simply Claims executed at signing.

## 6. Card and deck fit, and the corps

"Chancery development" collides with the **Chancery estate** (intrigue). Rename it **Embassy**: a Rider in the Capital, Market or Cathedral Town, which also gives sight of capitals you hold a Commitment with; the sight earns the slot. A second Envoy card (Crown reward) allows two talks at once at the price of deck dilution. Estate objectives weight the generator (Merchants pull Charters, Nobility pulls land), and each bundle shows estate effects up front (ceding: Nobility −1). **War Weariness can be played as a peace-only Envoy**, resolved on signing.

## 7. UX and AI opponents

Phone: three cards side by side, each with a theme icon, *You give* / *They give* columns of at most three lines, and a tilt bar; leverage as chips ("War score +2") that light their source on the map. Target 20 seconds. CPUs are the strongest argument for the idea: a CPU never builds an offer, it scores the bundles it is given with its own values and accepts any worth at least its walk-away (keep fighting, or 0 in peace).

## 8. My version

1. **Envoy.** A court card, Keep, 1 Energy (Cheaper: 0). Play it in Plan at a nation and name one **Ask**: a good or Gold, an Oath, a Charter, a Banner, Forgive, Withdraw, Embargo X, or Peace. One negotiation per pair per round. Openings are public; their contents are not.
2. **Corps rank 0–3.** Rank comes from an Embassy, a Crown or Merchants reward, or a rare Dispatch pick. Rank 1: 4 bundles. Rank 2: one reroll. Rank 3: nudge one line one step.
3. **Leverage.** Net leverage is capped at ±4.
   - In war: net war score ÷ 3, rounded down.
   - In peace, +1 for each of these:
     - you hold a Grievance against them;
     - you have an army in or next to their land, and they have none next to yours;
     - half or more of their route income runs through or into your land;
     - your Renown is 3 or more higher than theirs.
4. **Bundles.** Three bundles (Resources, Land, Commitments), each containing the Ask.
   - Other lines come from the giver's surpluses and the receiver's shortages and estate objectives, valued subjectively per side (section 5).
   - Tilt = 2 × net leverage; never more than 1 toward the lower-leverage side. Estate effects shown.
5. **Resolution.** The proposer sends one bundle. The recipient accepts, rejects or counters from its own draw, in the same Plan; the counter is final. No answer is a rejection. The deal executes in the Diplomacy step. CPU-to-CPU deals use mark-all-acceptable instead.
6. **Commitments** are recorded on the ledger and on the map. Keeping one to term: +1 Renown. Breaking one: −2 Renown, and the victim gains a Grievance.
7. **Claim** spends 3 net war score (8 for a capital). The land lines in a peace bundle are Claims executed at signing. Occupation earns war score only on territory taken in a battle against at least 2 defenders.
8. **Peace.** War Weariness can be played as a peace-only Envoy. Signing resolves it and resets war score.
9. **Send.** Up to 3 goods or Gold per partner per round. Not allowed during the countdown.

## Five-line verdict

1. Good idea, wrong weight: leverage and subjective values are the design; the corps is seasoning.
2. Let the proposer name the Ask, or generated bundles become a reroll slot machine.
3. Without threat-based leverage and needs-based values, peacetime deals are a dead vending machine.
4. Make Claim spend war score and count occupation only after a real battle, or land bundles are redundant and staged wars print points.
5. Use propose-and-counter for people and mark-all-acceptable for CPUs; rename the development Embassy.

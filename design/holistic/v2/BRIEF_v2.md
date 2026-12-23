# Holistic pass v2: brief for every agent

## What changed
The user has made two binding decisions (2026-12-19):
1. **Simultaneous turns.** Every seat plans at once, in secret, against the round-start snapshot. All plans reveal together and resolve together.
2. **No timing mechanics.** No Reaction cards, no interrupts, no initiative/turn order, no Now/Order tags, no "first come wins", no conditional/contingent orders, no limit orders. Inside a resolve step everything happens at once; conflicts are settled by published contest rules (strength, bids, sums), ties to the player lower in projected VP.

The starting proposal for this is `../simultaneous.md` (section 11 of the redesign doc). Treat it as a draft you may improve, not as fixed, except for the two decisions above.

This is a big enough change that every mechanic must be rechecked, not just patched. Many v1 mechanics were designed assuming one player acts, then the next (claims, sieges, influence races, market, spy ops, alliances, war declarations, peace, Diet, expeditions, pirates, rifts, upkeep timing).

## Read first
- `../BRIEF.md` (original goals and the six criteria)
- `../MERGED_v1.md` (the merged v1 redesign)
- `../simultaneous.md` (v1.1 simultaneous rules)
- `../cards.md`, `../round_flow.md`, `../review_cards.md`, `../review_round_flow.md` (round-2 work)
- Your own domain's v1 file and its review (e.g. `../military.md`, `../review_military.md`)
- Code if useful: `/home/claude/kleinstaaten/godot` (core/rules.gd, core/military.gd, core/economy.gd, ai/brain.gd, data/content.json). Do not edit code.

## The six criteria (from the user)
Each mechanic must be: interesting, meaningful, impactful, not too incomprehensible, offer an interesting decision space, and be offsettable if you do not pursue it (the strength of the offset can vary).

## Simultaneity-specific questions everyone must answer for their domain
- What does a player commit to in Plan, and what can they read from the snapshot? Is there enough information to plan well, and enough hidden to make it a real guess?
- Where can two plans collide? Give the exact contest rule. No timing, no seat order.
- Is there a dominant "safe" plan now that rivals cannot respond mid-round? (e.g. always turtle, always bid max)
- Does anything need a decision mid-resolve? It must become a pre-committed choice in Plan or a dispatch next round.
- Does round length/pacing change? (one resolve per round for all seats)
- Is the result readable when everything flips at once? What does the reveal show?
- CPU: how does Brain plan without seeing rivals' plans?

## Output
Write `v2/<your_domain>.md`, max ~1,800 words, structured:
1. What simultaneity breaks or changes in this domain (concrete list)
2. Proposal (rules, numbers, contest rules), with confidence per item
3. Interfaces with other domains (what you need from them / give them)
4. Offsets (how a player who skips this is not crushed, and how they push back on someone who goes all-in)
5. Cuts and simplifications (be willing to cut)
6. Test targets for the sim (stats + target ranges)
7. Risks and open questions

Plain prose and tables, short sentences. Do not edit any file outside `v2/`. Your final message: a 10-line summary and the top 3 conflicts you expect with other domains.

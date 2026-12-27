# V6 mechanics laboratory — cards, geography and action economy

## Objective

Find a structure that feels like a political-economy wargame with deckbuilding rather than a 4X with an arbitrary card gate. Test the proposition that economic and development choices are the strongest influence on a player's deck, military procedure is mostly map-driven, and diplomacy is mostly negotiated rather than drawn. Early survival tools should plausibly become the foundations of differentiated late-game economies without asking a player to choose an archetype in advance.

This is a separate experiment, not an implementation in Godot or a revision of the V6 philosophy. The prior economic/war lab continues unchanged.

## Model and controls

The Godot repo's `core/territories.gd` groups 2–5 territories per geographical region and permits multiple national holdings in a region. `map3d/minihex.gd` groups contiguous mini-hexes into territories. This lab uses a deliberately regular axial hex map with two territories per region and nine mini-hexes per territory. Hexes hold specific geology and built assets; territory connectivity is inferred from adjacent mini-hexes. Territory ownership, capital connectivity and integration determine access to assets. It is not the Godot map generator; no actual movement/pathfinding on individual mini-hexes, fleets, morale, fog or multi-party treaty AI.

Three scenarios alter regional geology and assets: oil-rich frontier, existing industrial corridor, and a regional estate interest. 2/3/4 actors, variable map widths (territories per actor 4/6/8), 18 or 20 rounds. Nations initially have different raw supply profiles, modest traits and a desired neighboring region. Oil, ore and food are sustained flows, limited oil reserves are stored, industrial capacity is finite each round. Local investments take time to mature. Autonomous neighboring commercial exchanges transfer actual surplus and gold. A deliberate commercial order only increases treasury; it is not a full treaty negotiation. A three-round oil disruption in seat 1 is applied to most games; dedicated paired controls omit it.

All variants use the same economic costs, geographic targets, and heuristic decision-making, except for the action availability/discount system being tested. Cards grant a small capacity discount (rare cards larger); there is no direct VP for cards, forces or battles. Some variants grant contextual discounts; these are diagnostic probes for an eventual richer card design, not final card effects. Attack needs a preceding preparation order against the same opponent; captures require a further successful assault within two turns. One operation and preparation are not synonymous with an entire war. The model lacks genuine coordinated campaigning and peace negotiations, so counts should not be read as human war frequency. Endgame standing is an active capability score plus retained milestone accomplishments, not a tested victory threshold.

Agent selects highest-scored action sequentially subject to remaining budget and unique target. It is not a strategic optimizer: card acquisition heuristics directly value current shortages, available capacity, and optionally prior drafted families. No intentional long-term combo planning, hidden information, or adversarial search. Metrics of displayed choices count instances rather than human cognitive load.

## Competing action systems

| Label | Rule |
|---|---|
| Menu | Universal economic/military orders, no deck. Baseline 4X-like control. |
| Strict | All deliberate orders require a matching card, including military and commercial orders; routine trade still automatic. |
| Economic | Only extraction, industry, network/institutions and repair require cards; non-economic orders always accessible. |
| Hybrid | Every core order available. Match an economic/development card to reduce cost; military/commercial orders generally uncarded. |
| Dual | As hybrid, but civil orders within the deck scope require consuming any card; a matching card reduces cost, other cards become basic effort. |
| Tableau | Three persistent drafted institutions available once each per turn; no shuffled hand. |
| Program | Hybrid with predictable discard/deck cycle instead of reshuffling. The agent does not plan advanced deck sequencing. |
| Engine | The operating physical assets themselves rebuild the deck each round, up to three additions per family plus starter cards; disconnected or damaged assets stop contributing. No separate draft. |
| Reserve | Hybrid with up to two unused cards retained. |
| Flex | Hybrid, each family also supports one related economic action at a smaller bonus. |
| Charter | Persistent three-slot institutions require two operating assets of their own family to provide a discount. |
| Synergy | Hybrid cards grant additional discount when complementary local assets actually exist. |
| Convert | Hybrid; instead of a draft, a card may become one of at most two persistent institutions if its supporting infrastructure is operating. It leaves the deck. |
| Flexconvert | Cross-use cards plus conversion to institutions. |
| Cooldown | Unused portfolio cards remain available; a used card family rests for a round. Deterministic rotating tools, cross-use, drafted upgrades. |
| Subsidized menu | Menu with blanket one-capacity discount on every civil order, giving an optimistic no-deck efficiency comparison rather than a fair equal-power balance control. |

Regularly draft one of three visible offers (or pass/replacement), never a bespoke archetype; 9 starter cards, cap 11. Hand sizes 2/4/6 tested. Different scopes test two production families, four economic/development families, or seven families including military, frontier and diplomacy. `menu` and asset engine do not draft; tableau uses three persistent slots. No deck or asset acquisition grants VP directly.

## Primary experiments

Core: 1,152 games, 8 modes × 3 scenarios × 3 actor counts × 16 seeds. Holdout: 672 games on different seeds 1000–1015, larger maps (8 territories per actor), 20 rounds. Variations: 1,650 games comparing hand size, scope, draft focus, shortlist and order count, tighter worlds. Radical alternatives: 1,152 games, seeds 2000–2015. Dedicated oil-shock counterfactual: 1,152 games, seeds 3000–3011. Orders: 480 games, seeds 4000–4015. Conversion: 864 games, seeds 5000–5015. Candidate comparison: 768 games, seeds 6000–6015. Total 7,890 reported runs, excluding pilots and reruns.

All values below are arithmetic means across equally sized map/actor groups, not significance claims. `war` is fraction of games with any completed engagement. `blocked` is fraction of initially affordable action **types** unavailable purely because of cards; crisis block considers an affordable oil-extraction site during shortage. Assault block considers an affordable assault after prior mobilization. These are deliberately conservative diagnostics (does not count actions made affordable only by discounts). `choices` is distinct action/territory/hex/card-grade combinations per attempted order; `presented` is the heuristic shortlist width. `matched` is the share of orders enhanced by a card. `early_family_matches` is the fraction of late enhanced orders using the family of an early draft (not necessarily the same card). `repeat_family` is the fraction of late drafted cards in families drafted in the first half, conditional on having drafts in both halves; zero in no-draft models is not evidence of low continuity.

### 1. Hard gating creates the wrong commitment

| Core mode | Games with war | Battles/nation | Blocked action types | Standing | Shortage rounds | Trade volume/nation |
|---|---:|---:|---:|---:|---:|---:|
| Menu | 89.6% | 1.83 | 0.0% | 30.52 | 44.5% | 3.78 |
| Strict | 52.8% | 0.33 | 47.6% | 33.30 | 58.7% | 6.82 |
| Economic gate | 100% | 2.56 | 19.4% | 31.56 | 55.4% | 2.17 |
| Hybrid | 99.3% | 2.20 | 0.0% | 32.21 | 49.9% | 1.90 |
| Dual | 99.3% | 2.19 | 0.0% | 32.03 | 50.0% | 1.93 |
| Tableau | 100% | 2.43 | 0.0% | 31.42 | 62.0% | 2.36 |
| Program | 100% | 2.22 | 0.0% | 32.11 | 49.9% | 1.74 |
| Physical engine | 100% | 2.18 | 0.0% | 31.47 | 47.2% | 1.82 |

Strict cards block **81% of otherwise affordable assault opportunities** after preparation and 26% of affordable local oil responses. Full economic gating blocks 16% of affordable local oil responses, and the agent sometimes chooses military action rather than its unavailable development options. Strict's higher absolute standing is no argument for using it: fewer damaging battles, no direct military VP, and a weak agent combine to inflate this comparison. In unseen worlds strict still blocked ~49% of eligible types, ~77% of affordable prepared assaults, and ~36% of potential local oil responses. Hybrid, dual, tableau, program, and physical engine block none of these basic actions.

**Decision:** Do not gate fundamental expansion, construction, repair, recruitment, movement, defense, assault, or diplomacy on a random hand. A card may provide a superior method, special project, situational capability or new opportunity; it should rarely be the sole way to perform a basic action. This preserves the consequences of deliberate geography, preparations and resources. It does not mean every action is free or every technology unlocked at all times.

### 2. Keep the deck narrow, not the strategy narrow

Hybrid variation runs, three scenarios, 3 players:

| Deck scope | Distinct choices/order | Battles/nation | Card-enhanced orders | Late drafts matching early families | Standing |
|---|---:|---:|---:|---:|---:|
| Production only (2 families) | 74.2 | 2.10 | 43% | 98% | 31.59 |
| Economy + development (4) | 89.9 | 2.08 | 60% | 74% | 32.35 |
| All domains (7) | 104.6 | 2.97 | 67% | 51% | 31.40 |

Two families over-concentrate draft picks; widening to seven dilutes continuity while adding operational choices and war. Four is a useful starting width (not a final deck taxonomy). This round's wider variant does not distinguish a few military special cards from equal military emphasis, so we cannot conclude military cards should be absent. We can conclude that a universal army/diplomacy hand is a poor default for this prototype.

The draft-focus heuristic (low/default/high) changes early-to-late family recurrence from 62% to 74% to 82%, but mean standing barely changes (32.32/32.35/32.43). This demonstrates that prior choices can steer future drafting without clear performance necessity. It does not demonstrate human emergent strategy: recurrence is partly built into the heuristic, and only about half of late enhanced orders use an early drafted family. Do not mandate a lane, reward having many cards of a defined type, or equate repeated draft labels with a satisfying engine.

### 3. Reduce branching at the interaction level

The no-shortlist hybrid average is 89.9 distinct action/site/card-grade combinations per attempted order. A two-candidates-per-action-type shortlist presents 9.9, with identical aggregate outcomes on these seeds. The same approximate reduction holds for dual, persistent institutions, deterministic hand and physical engine. This is by construction: the agent's highest-scored choice is preserved, not proof that humans will enjoy recommendations or choose optimally. Keep the full map inspectable and never hide a legally available alternative. Use family-first and location-first navigation, show one useful recommended site plus one alternative, not all permutations. A player selecting a territory first should see relevant cards and feasible actions; a player selecting a card first should see eligible sites.

### 4. Shared production, limited parallel orders

Dedicated seeds, hybrid deck and shortlist:

| Order economy | Orders/nation/round | War games | Battles/nation | Mean standing |
|---|---:|---:|---:|---:|
| Single shared | 1.00 | 29.2% | 0.16 | 26.52 |
| Two shared | 1.98 | 100% | 2.28 | 31.94 |
| Three shared | 2.80 | 100% | 3.29 | 33.09 |
| Civil-first (one reserved civil order) | 1.66 | 92.7% | 1.53 | 25.86 |
| Two shared + separate military slot | 2.14 | 100% | 2.84 | 31.67 |

One universal command slot makes opportunity cost extreme; military preparations crowd out investment. A free separate military slot boosts operations, even while spending real production. Reserve a civil slot every round and economic throughput and standing actually fall under this simple policy (it cannot always use it when needed). Two shared high-level choices is a credible starting scale, but do not take this as a final number; the previous war lab distinguished recurring operations from the decision to launch them. The prototype should allow standing military orders and ongoing projects so players need not repeatedly issue each movement/build step. Diplomacy offers should not consume scarce generic command slots merely to represent conversation.

### 5. Radical alternatives

On fresh maps, basic hybrid card bonuses apply to ~60% of orders. Cross-use cards reach ~71%, contextual synergy ~68%, retained hybrid ~55%, tableau ~36%, prerequisite charter ~30%. The physical engine reaches ~58% without a separate drafting action. Cross-use raises usefulness without extra resource categories or gating; in the small-hand test (2 vs 4), ~62% of orders still get a bonus compared with ~46% for ordinary hybrid. Its slight higher standing is partly the greater frequency of discounts. The impossibly generous blanket-discount menu reaches 32.47 standing compared with flex 32.45 and basic hybrid 31.85; a deck is not justified by raw efficiency.

| Radical mode | Mean standing | Card-enhanced share | Battles/nation | Trade volume/nation |
|---|---:|---:|---:|---:|
| Menu | 30.38 | n/a | 1.95 | 4.06 |
| Subsidized menu | 32.47 | n/a | 1.43 | 2.25 |
| Hybrid | 31.85 | 59.6% | 2.29 | 1.82 |
| Retained hybrid | 31.40 | 55.4% | 2.35 | 1.93 |
| Cross-use | 32.45 | 71.3% | 1.79 | 2.18 |
| Cross-use, small hand | 32.44 | 62.4% | 2.11 | 2.15 |
| Local synergy | 32.59 | 68.4% | 1.72 | 1.88 |
| Persistent tableau | 32.00 | 36.3% | 2.36 | 2.31 |
| Operating asset deck | 31.49 | 57.8% | 2.13 | 1.91 |
| Prerequisite charter | 30.23 | 29.5% | 2.42 | 2.95 |

The local synergy variant increases shortage rounds (59.3% vs hybrid 51.2%) despite higher standing, an example of an engine building itself beyond its supply base. This is useful emergent friction, but we have not tested whether it is enjoyable or whether the leader can be meaningfully contested.

The oil-shock paired counterfactual is inconclusive: average exposed seat's end standing changes by -0.10 hybrid, -0.55 flex, +0.79 strict and +0.57 physical engine. During the shock, mean capacity falls by 0.87 hybrid, 1.18 flex, 1.68 strict and 0.55 physical engine. Recovery remains below the paired reference in all of these. End standing is noisy as rivals' actions diverge. Strict can improve its final score by avoiding conflict, which does not make it more adaptable. Cross-use should not be sold as proven shock resilience; it is a candidate for useful hands.

### 6. Turning cards into institutions

Conversion consumes the same draft opportunity, removes the chosen card from the hand/deck, and opens one of two standing institution slots. It requires operating infrastructure in that family; the discount stops when the assets are lost/damaged/disconnected. No direct milestone award. On fresh larger worlds:

| Mode | Standing | Matched orders | Battles/nation | Conversion count/nation |
|---|---:|---:|---:|---:|
| Hybrid | 34.21 | 58.6% | 1.70 | — |
| Flex | 35.09 | 73.2% | 1.18 | — |
| Convert | 34.27 | 66.1% | 1.54 | 1.65 |
| Convert, 2 cards | 34.57 | 51.5% | 1.76 | 1.56 |
| Persistent tableau | 33.71 | 35.6% | 1.93 | — |
| Physical engine | 34.27 | 58.9% | 1.62 | — |

Conversion is a genuinely different progression from simply collecting more cards: early economic tools can become lasting institutions that depend on actual developed assets, and the deck changes as a consequence. In this experiment it does not radically increase standing. That is fine; the interest is in how choices feel and whether institutional dependence provides desirable strategic vulnerability. Conversion lowers the draft-based family-overlap metric partly because converting replaces drafting. Do not interpret that as decreased strategic continuity. The agent used installed institutions only ~2.2 times/nation in the 20-round experience. The effect needs stronger, distinct benefits if the extra layer is justified.

### 7. Candidate bundle versus the deckless alternative

On another unseen seed set, compare cross-use + conversion to a deterministic cooldown portfolio, simple hybrid, and the asset-generated deck. The new maps are narrower than the preceding conversion test, and longer than core.

| Mode | Standing | Enhanced orders | Battles/nation | Conversion/institution use per nation |
|---|---:|---:|---:|---:|
| Hybrid | 31.21 | 56.7% | 3.00 | — |
| Flex | 31.92 | 68.6% | 2.58 | — |
| Convert | 31.58 | 62.0% | 2.95 | 1.77 / 2.16 |
| Flexconvert | 32.15 | 70.5% | 2.50 | 1.76 / 2.82 |
| Cooldown | 31.21 | 62.5% | 2.98 | — |
| Flexconvert, two-card hand | 30.89 | 62.7% | 2.90 | 1.58 / 3.98 |
| Cooldown, two visible tools | 31.16 | 56.3% | 2.91 | — |
| Physical engine | 31.57 | 56.7% | 3.02 | — |

Cross-use consistently improves card usefulness, even with limited visibility. Flexconvert produces a small standing and trade improvement (2.49 vs baseline 2.20 trade volume/nation) while increasing matched orders. But conversion itself adds little to flex's standing (32.15 vs 31.92), and a two-card hand combined with conversion performs worse. Avoid claiming that the bundle is definitively best or that a two-card hand is sufficient. The cooldown option is a genuine competing method, not strictly inferior; it trades surprise for forward planning and may be preferable with simultaneous play. A physical engine is the most radical deckless-draft direction, because territorial development itself alters the deck.

## Interpretation and limitations

The results are primarily about **availability, order pressures, coherence and feedback**, not strategic depth. These simulations cannot measure the joy of a surprising card, negotiation, bluffing, discovery, readable planning UI, simultaneous-play timeout, war doctrine, or human analysis paralysis. The heuristics tend to invest in current economic utility, track previous family picks and make locally greedy decisions; they do not discover elaborate card combos. Simulated choices are not evidence of equilibrium or archetype viability. All modes self-play against the same system, so higher standing does not establish that they would be fair against another mode or in the real game. The active standing formula has no scored commercial routes or diplomacy, and captured assets are coarse. More powerful cards can create larger discounts, confounding total efficiency with action system. The blanket subsidy is deliberately an optimistic bound, not an equal-power control. None of the tested card designs does much more than modify cost; the next prototype must make concrete card effects meaningfully different from coupons.

The most robust directional findings: avoid mandatory card gates, keep strategic depth in the physical shared map, keep a few flexible tools visible, limit order management without artificially severing economics and warfare, and make cards create compelling optional opportunities. A deck that only discounts construction is not worth its bookkeeping; test effects that alter how a player produces, connects, converts or deploys capability. See [mechanics direction](MECHANICS_DIRECTION.md) for a small testable rules candidate rather than a patched full 4X.

## Reproduction

Run from this directory with Python 3.10+ (no third-party dependencies).

```sh
python -m unittest -q
python sweep.py --stage core --seeds 16
python sweep.py --stage variations --seeds 10
python sweep.py --stage holdout --seeds 16 --offset 1000
python sweep.py --stage radical --seeds 16 --offset 2000
python shock.py
python sweep.py --stage orders --seeds 16 --offset 4000
python sweep.py --stage conversion --seeds 16 --offset 5000
python sweep.py --stage candidate --seeds 16 --offset 6000
python vignette.py --mode flexconvert --seed 6000
```

Summary CSVs are checked in; per-game CSVs regenerate on demand. 12 unit tests pass. The vignette displays actual chosen hexes, available hand, installed institutions, resource needs, supply and production per round. It is an inspectable agent trace, not a playable UI.


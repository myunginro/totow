# TOTOW V6 — provisional mechanics direction: develop a national engine

**Status:** design candidate for playtest, not finalized rules. [Research results](ACTION_SYSTEM_RESULTS.md) support a direction, not concrete balance numbers. The [V6 philosophy](../../context/docs/design_philosophy_v6.md) remains the governing brief.

## Design thesis

A conventional 4X usually lets the player choose from a large, stable action/technology menu, then executes that strategy through many cities, units and regions. A deckbuilder constrains and shapes the methods at hand, and makes earlier choices affect later ones. TOTOW should keep the shared geopolitical map and durable consequences of the former, but use the latter to create a changing national toolkit.

**The cards should change HOW you build, not decide WHETHER you can build.** They are institutional initiatives, methods of production and political-economic tools. The map determines what is possible and worthwhile. Economy determines what can be sustained. Deck decisions give a nation a direction that can be revised as the situation changes. A nation should never select "naval archetype" at setup, receive an unrelated preset deck, and play essentially the same strategy on every map.

## What belongs in the map engine, and what belongs in the deck?

| Domain | Universal rules | Card/institution opportunity | Streamline |
|---|---|---|---|
| Explore | Visibility from controlled territory, formations, trade routes; targeted reconnaissance | Survey methods, intelligence networks, better inference | No exploration card to see an adjacent enemy. No individual scout micromanagement; consolidated area reconnaissance. |
| Expand | Claim adjacent land, supply, integration, regional control and capacity costs | Settlement programs, surveying, land reform, migration/transport | Map claim orders are always accessible if legal. One territorial claim order, not one per mini-hex. |
| Exploit / economy | Automatic raw resource flow, operating capacity, reserves and trade delivery | Extraction methods, industrial conversion, procurement, specialization, project bundling | No repeated harvest cards, no manual factory staffing per round, no inventory puzzle for every material. |
| Develop | Local asset slots, construction, maturation, capability prerequisites, repair | Most card-driven: institutional initiatives, infrastructure programs, contextual building upgrades and new project methods | No parallel generic tech tree AND deck AND separate perk tree. Treat institutional cards as progression. |
| Exterminate / warfare | Recruit, assemble, mobilize, supply, move, hold, assault, breach, occupy, integrate | Minority: logistics doctrines, preparation methods, unusual operations and enduring military institutions | No draw to move, defend, retaliate, or stop a campaign. One formation/campaign order rather than commands to every soldier/hex. |
| Diplomacy | Propose/accept/refuse trade, access, ceasefire, alliance, boundary settlement; credibility and time limits | Rare institutional improvements such as consular network enabling improved treaty administration, not an accept/refuse card | No diplomatic action-point tax for each message. Proposals should be structured, few, and resolved by counterparties. |

This is not a design that adds a card game to six independent subsystems. One development engine creates resources, capabilities and constraints shared by all domains. Military operations and diplomacy are ways to defend, access or disrupt it.

## Round loop for a first human-scale prototype

1. **Read the state:** production/supply forecast, ongoing commitments, map changes, approaching completions and visible rival preparations. Routine income, commercial deliveries and progress calculate automatically.
2. **Select initiatives:** small hand of three or four economic/development cards (test two if players can still pivot), a short lane of ongoing national projects, and at most two installed institutions. Show core actions in context. Select two major commitments in an experimental turn: e.g. develop an oil field and mobilize an army, or build rail and expand. Not a final action count; the allocation of production matters more than the count.
3. **Give operational intentions:** choose/modify formation campaigns, assign objectives and active defense. Previously given orders continue until interrupted/completed, paying upkeep and deployment costs. A modification is a significant choice; don't reissue unchanged commands.
4. **Negotiate:** propose or respond to deals independently of the hand. The actual agreed flows are constrained by supply, geography and treasury. Limit active offers/notifications rather than making words cost military industry.
5. **Resolve simultaneously:** produce/settle/develop, resolve overlapping claims and operational conflicts, apply occupation/damage, deliver trade subject to actual control. Show consequences and revised forecasts.
6. **Occasional draft/review:** three qualified initiatives, take one, replace an existing card, convert a qualifying card into an institution or pass. Do not offer another independent technology menu. Draft is one decision, not a pregame build order.

Not all phases require distinct interfaces or timers; they can be simultaneous planning controls. The prototype's two shared commitments is a cognitive-budget hypothesis. It should be tested against independent military bandwidth and persistent orders rather than copied directly.

## The card design: cross-use initiatives with permanent development

Each card should have a readable **primary application**, optionally one related **secondary application**, and a contextual consequence based on the actual map. The card can be played at an owned site (or a valid frontier project). A useful card may serve a second role later. Its applications should be easy to infer, not a cross-product of seven tags and fifteen traits. Start with four broad economic/development tool families, not four exclusive victory paths.

| Family | Immediate need | Later direction | Complementary families |
|---|---|---|---|
| Resource access | Survey/develop a deposit, cover fuel or food shortage | Stable supplying region, diversified resource chain | Network, industry |
| Industry | Build/repair capacity, improve operating method | Industrial complex, conversion, arms modernization | Resource, institutions |
| Networks | Connect a productive site or route, secure transport capacity | Regional integration, export corridors and operational logistics | Resource, industry |
| Institutions | Address an administrative/development constraint | Enduring knowledge, charter, specialized capability | All, but specific physical prerequisites |

A card need not carry all three types of effect. Use commons for useful flexible methods, uncommons for synergistic investments, rares for significant conditional capabilities with clear dependencies. A rare card shouldn't simply award more points or hand an underdog an overwhelming army. Comeback mechanisms can improve access to new opportunities during crisis (e.g. a small catch-up pool of useful methods), not invalidate a leader's earlier choices.

### Illustrative cards (test text, not final values)

- **Geological Survey:** improve the speed/efficiency of a valid extraction project, or help plan the route to a known deposit. Early on, it addresses immediate scarcity; later it supports a chain of specialized resource assets. Does not summon oil where none exists.
- **Standardized Works:** build or restore an industrial site using fewer scarce production commitments; when a connected industrial complex is established, it can qualify for an enduring technical bureau. Bureau changes repair/retooling or conversion possibilities (not just cheaper everything).
- **Railway Program:** choose to connect a developing site or strengthen an existing route. Network matters both to commercial throughput and supply of operations. An opponent taking the junction can disrupt these benefits without deleting the nation's technical knowledge.
- **Fuel Administration:** a later conditional tool for a nation with operating fuel access and infrastructure. It makes reserves and deployment more dependable, not unconditional mechanized unit power.
- **Public Works Office:** a flexible development institution from repeated investment/repair; later it can support regional integration or recovery.

These are examples, not a card list. A player might take Geological Survey because they need ore now, then discover that their new network makes oil and mechanization worthwhile, or because a nearby neighbor threatens their extraction route they may instead pursue resilience/defensive production. That is endogenous direction. We want **path dependence without a predetermined path**.

### Institutional conversion

Test a card-to-institution mechanic as an alternative to collecting more and more cards:

- Useful early initiative offers immediate methods while circulating in the deck.
- Using it helps build real infrastructure, which can satisfy a later qualification.
- On a draft/review, convert an eligible initiative into a permanent but limited charter/institution. The card leaves the circulating deck. This sacrifices a flexible draw and a new draft to gain dependable capability.
- Its access to production-dependent benefits requires the actual underlying assets to operate. Its discovered knowledge can remain even if the asset is lost. Use existing active/milestone standing, not a parallel score track.
- The institution has a distinct effect (e.g. permits an industrial conversion or improves the sustained logistics of a formation), not just a blanket discount. Avoid stacking several institution effects on every order by default.

Example trajectory: early Standardized Works → functioning connected factories → institutional technical bureau → more sophisticated military production choices. A second nation takes Railway Program to connect an agricultural surplus to a trade partner → transport institution → viable maritime/land logistics and commercial influence. Neither nation had to preselect a class, and both can still change course.

## Three competing prototypes to put in players' hands

1. **Cross-use circulating deck (reference candidate):** every legal action available, hand enhances/provides distinct methods, 3–4 cards, small draft, no compulsory conversion. Most directly brings deckbuilding decisions without threatening fundamental agency.
2. **Living national deck:** same basic actions but card conversion into institutions, or cards generated by constructed assets instead of draft. Test these separately. Geography and physical development are part of deck evolution; losing economic access changes the toolkit. This is the more distinctive candidate but carries greater economic snowball risk. Avoid stacking conversion AND card generation AND a parallel permanent upgrade tree without clear evidence each is necessary.
3. **Deterministic portfolio/cooldown (deckless control):** draft a small visible portfolio of political-economic initiatives; using a method exhausts it for a round, unused remains available. No shuffle. Or try small permanent projects with scheduled activation. Does the predictability make simultaneous strategic planning more interesting than a random hand? If so, keep the satisfying engine-building but abandon traditional random draw. The lab did not establish a decisive winner.

A fully conventional menu with equal expected power should be a comparison control, not an automatic fourth production path. If cards only give one production discount, the conventional menu is likely simpler and better. Distinctiveness must come from cards changing the ways to combine existing game systems, not from their visual presentation.

## Prevent analysis paralysis

- The map determines immediate needs. Show concrete bottlenecks (e.g. three oil supply short, one rail connection missing, mobilization uses the remaining stock), not an abstract list of viable archetypes.
- Cards are visible tools, not a new menu of every possible site combination. Player can select a territory and see relevant actions, or select a card and see valid/recommended locations. Show costs, opportunity and one alternative; keep all legal sites accessible through the map.
- Show at most a small number of draft choices at once (prototype three), rareness indicated by what the effect does, not by a larger separate market. Pass/replace/convert is optional, and no complex trade-up tree.
- Reuse common verbs: extract, build, connect, institute, repair, claim, mobilize, operate, negotiate. Cards alter or combine these verbs rather than spawning dozens of one-off bespoke actions.
- Parallel processes continue automatically with clear completion forecasts; avoid manual per-hex orders, per-factory assignment, repeated collection, repeated trade proposals, maintaining five redundant victory meters.
- Prefer legible conditional effects: connected assets, regional completion, sustained access, preparation. Avoid nested if-statements referring to hidden hands or multiple timing windows.
- A player should be able to see why a tool is useful without calculating dozens of terminal combos. Some late surprising synergies are desirable. Distinguish interesting strategic uncertainty from a random inability to execute a known plan.

## What to test before card balance

Build small interactive scenarios with equal expected effect strength: a threatened oil supply, industrial corridor under potential attack, and contested regional completion. Have players alternate between the deck, institutional conversion and cooldown prototypes. Record deliberation time, dead/irrelevant cards, number of times a core action is blocked (must be zero by cards), alternative responses to crisis, early useful tool subsequently leveraged, turning-point decisions and surprise vs frustration. Record whether humans actually pursue strategically distinct military and industrial objectives and whether the menu is as engaging as the deck. Compare genuine player policy rather than assuming the heuristic results establish fun.

Proceed to card families, military logistics and score-aware objectives in a small number of representative operations rather than a complete deck library. Verify that active defense can beat aggression, that economic specialization can outgrow costly defense, that attack can exploit vulnerability, and that acquiring access can be worth a war. Keep victory/endgame and actual tactical logistics unresolved until the next prototype supports meaningful human responses.


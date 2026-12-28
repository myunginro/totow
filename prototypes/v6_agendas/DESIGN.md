# V6 — Enduring estates, bargains and institutional execution

## Design decision

Domestic politics should generate competing strategic incentives and affect a nation's ability to execute its plans. It should not be a quest list, loyalty meter maintenance game, independent victory strategy or random refusal of routine orders.

Three layers should be distinct:

1. **Enduring interests.** Estates derive their interests from constituencies, geography, economic activity, institutions and existing relationships. These interests can coexist and conflict. They do not disappear when one request is satisfied.
2. **Political bargains.** Occasionally an estate offers concrete assistance in exchange for a policy undertaking or achievable material objective. The player may accept or decline without a penalty for declining. An accepted promise has a legible consequence if broken. A change of strategy remains legal, including war against a promised trading partner.
3. **Institutional execution.** Assistance means usable organizational capabilities through controlled, functioning local networks: prepare paid personnel or industry sooner, facilitate a foreign project, repair or administer territory, or reduce a limited coordination burden on a specific paid action. No additional army strength, industrial goods, new income or VP are created by agreement.

Culture is represented through the enduring composition, interests and institutional arrangements of the nation. Technology remains applied knowledge. Commerce remains a specialization of productive economic activity. None needs its own direct victory points.

## Experimental implementation

Four diagnostic constituencies: industrial, landed, commercial and civic. These are not final universal estate definitions. Different national constitutions can later change their identity, base, influence, organization and the relative importance of interests. Test profiles give different relative political priorities without modifying base production or combat stats.

| Estate | Outcome in prototype | Possible concrete service |
|---|---|---|
| Industrial | Increase real powered industrial output, with preferences for constrained inputs | Shorten a paid factory project or provide bounded coordination work |
| Landed | Integrate an adjacent territory in a particular region; alternate full-region and physical foothold objectives | Shorten already paid recruitment preparation, coordinate fortification or mobilization |
| Commercial | Actual deliveries with a named partner, or an ongoing relationship | Administer paid licensing/concession or route investment |
| Civic | Improve actual food fulfillment or restore a specific damaged/unintegrated locality | Assist paid repair or administration |

Compare no support; static service; passive outcome matching; directional interest without reward; one, two or four simultaneous promises; earned versus upfront assistance; narrowly timed assistance versus bounded coordination service; periodic versus event-triggered proposals; whole region versus partial real control; sustained trade versus instantaneous achievement; background enduring interests; decision-agent forecast of political and material opportunity costs.

No changes to the production game. New subclasses run on the existing coupled engine, with hybrid regional market, actual logistics and formation combat, applied technology diffusion and national will. No new points. Legacy commerce milestone remains disabled in this experimental branch of the solver.

## Conclusions to carry forward

- Use enduring interests as background context. Do not mistake a constantly refreshing mandate for an enduring interest.
- Offer at most one major active government bargain initially, with the other estates' interests still visible and relevant. More simultaneous promises did not consistently yield better outcomes.
- Prefer assistance up front (or delivered over time) for a real undertaking. A reward withheld until the problem is already solved is often unusable. Upfront aid must not be a consequence-free freebie.
- Not all promises are the same. Construction and territorial acquisition can be verified as attained states; trade and policy alignments have duration. A two-checkpoint trade success does not mean merchants no longer care about that partner. Consider ongoing relationships, not deadlines for every estate desire.
- Treat deliberate betrayal differently from external interference: lost shipments due to a blockade or supply failure can interrupt an estate's capacity to help, but should not automatically be treated as a ruler's broken promise. Defensive action after another nation initiates war is distinct from initiating that war.
- Limited institutional coordination work is a useful fallback for very narrow services that seldom find a valid paid job. The tested cost reduction represents abstract procurement/coordination capacity, not free oil, ore, personnel, cash or a universal building speed multiplier. Keep it specific and explainable.
- Event-driven offers alone do not guarantee low cognitive load: responding to state changes produced more accepted promises than periodic review in this experiment. Production UX should cap notifications, group them, and expose durable interests without repeatedly soliciting acceptance.
- A persistent political relationship needs **future material stakes** beyond short-lived goodwill: lost future collaboration and opportunity to redirect an organization's resources, without clawing back resources or units already delivered. Test this before finalizing promise-breaking consequences.
- Political influence is not the same as hard limits on military command. The AI-only forecast experiment changes estimated desirability, not legal actions or resolution.

## Next design slice

1. Replace diagnostic static interest weights with actual estate constituencies and specific institutions (who controls an officer network, production district, shipping network, local administrative network).
2. Design durable relational cooperation that can be weakened or redirected by persistent conduct, rather than infinitely repeating a fixed term of quest rewards. Test deliberate abuse where an opportunistic player takes an upfront benefit then chooses a strategically beneficial breach. No permanent treasury earmark.
3. Generate contested obligations deliberately: territorial claim overlaps an energy field or merchant relationship; military commitments strain consumer supply and civic supports; mobilization needs contest industrial requirements. Evaluate meaningful counterfactual choices (including choosing no new action), not only the number of mandates completed.
4. Test localized institute accessibility, capture, loss of physical transport, repair and substitute capacity. Existing capital fallback is deliberately permissive.
5. Design the deck representation after demonstrating these stakes: a card can offer a research/industrial/administrative undertaking or estate sponsorship when contextually appropriate, not replace the player's military/diplomatic orders. Keep enduring relationships off the card draw and avoid a parallel political deck economy.

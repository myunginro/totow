# V6 decision: constituencies as a property of the nation, not a new minigame

## Scope

Estates explain who can organize a nation's real activities and what outcomes they prefer. Institutions determine the channels through which the state uses that organization. National will summarizes realized welfare, war progress and internal cohesion. They are distinct conceptually, but none needs its own player-managed currency or VP track.

The recommended minimal layer is an observable profile derived from the existing map and economy. This is a design proposal, not yet a production mechanic. The experiments below retain previous alternatives for reproducibility.

* Industrial interests arise from operating factories, industrial capacity and access to inputs.
* Landed interests arise from established agricultural communities and subsistence production; not all conquered population immediately constitutes a loyal landed network.
* Commercial interests arise from transport infrastructure and sustained actual trade, including intermediary services. Signing a deal alone creates no constituency.
* Civic interests arise from integrated population, functioning communities and access to essential goods. This is a provisional abstraction, not a mandatory fourth faction or a claim that the clergy are identical to civic society.

Installed assets are a relatively durable base; recent actual activity establishes usable organization. A temporarily idle factory retains some institutional capability but does not produce goods. Captured, damaged or disconnected assets are not a global source of assistance. The exact smoothing, weights and labels are provisional; present the causes to the player rather than four numerical meters to optimize.

## The player interface and causal loop

Inputs already present in the game: development location, production commitments, trade routes/rights, recruitment, war objectives, integration and institution investments. The interface should surface salient interests and concrete dependencies alongside the relevant action: e.g., your officer corps is tied to established agricultural districts; an import-dependent industrial constituency favors access to a field or a stable shipping agreement. These are explanations, not generated missions or commands.

Do not automatically follow or reject estate preferences. A player can choose a different strategy. A political consequence should be grounded in a specific relationship or institution already being used, and should affect its particular service, not every action, national production, or direct VP. A downturn can cause hardship or erode the ability to organize; it is not necessarily disloyalty. A hostile decision can damage an established bargain, but do not levy punishment twice for the same lost shipment.

A trained institution provides a specific operational service (existing recruitment preparation, processing foreign rights, freight coordination using actual remaining route capacity, integration assistance). Ordinary actions retain their normal costs and feasibility. Do not add a second estate-discount layer. In the simplest implementation, reuse existing service rules and display dependencies; if institutional ownership is made mechanical, one paid delegated service can depend on existing local organization, while a direct public alternative costs more to establish and remains vulnerable to physical loss. Avoid a menu of governance modes for every project until an actual dependence creates a decision worth making.

Cards should primarily unlock or specialize real investments and logistics; they may change which established institutions or assets a nation relies on. Do not print estate tokens, permanent general loyalty bonuses or a science/culture currency. Future asymmetry should be differences in starting institutional arrangements, local dependencies and available cards, not four mandatory interest tracks. A nation can excel at trade or institutions only insofar as that helps its material and military position.

## Explicit cuts from the candidate v6 implementation

| Discard / park | Reason |
|---|---|
| Rotating estate agendas, refreshable missions, quest completions | Duplicates material goals and invites checklist play. Keep enduring interests as contextual information. |
| Spendable cooperation, favor, loyalty and influence points; point maintenance | Creates a parallel economy and optimization tax. |
| Zero-sum estate power pie, detailed population-class allocation/ownership | Current proxy can change naturally without zero-sum assumptions. Actual ownership may matter later for specific asymmetry, not general simulation. |
| Automatic estate discounts on each turn, even diminishing or tied to construction | Ubiquitous, largely redundant with existing institutions; narrower time savings mostly accelerate the same industry action. |
| One rotating patron/compact and switch timers | Almost never meaningfully switches under the tested policies. |
| General withdrawal and cooldown states | Physical loss of trade already imposes real cost; reserve breach consequences for actual commitments, not blanket cooperation flags. |
| Standalone institutional, research or cultural VP strategies | They facilitate national power, not substitute for it. |
| Mandatory consent, random order failure, pervasive output penalties | Avoid losing control to administration. Retain actual feasibility, paid preparation, particular agreements and will. |
| Separate direct-vs-delegated construction choice everywhere | Park unless a local vulnerability or cost trade-off demonstrably matters. |

Retain visible, enduring conflicts of interests, local material causality, explicit agreements where they independently matter, specific institutional capabilities, national will and opportunities to rebuild or diversify. Political friction should be a reason to choose between meaningful alternative plans, not a meter to top off.

## Next test, gated on the cut list

A player-facing choice experiment with matched material options: trade for oil versus gain physical access; expand domestic industry or disperse supply; mobilize through a local existing officer network or invest in a more robust service. Present only the existing action UI and a short dependency explanation. Compare against an otherwise identical model with no estate-specific modifiers. Measure whether choices change, whether economic/military plans remain readable, whether alternative institutions are actually built before disruptions, and whether the player can recover after a loss. If the answer is no, keep estate profiles as explanatory flavor and simplify the underlying institution rule further. No further political subsystems until this passes.

# Twilight of the Old World — V6 Design Philosophy

**Status:** Foundational design direction, not a rulebook or implementation specification.

This document establishes the north star for V6 and records the initial critical design discussion. The existing prototype and earlier rules are a rough framework, not constraints on the redesign. Every mechanic is open to revision, replacement, or removal. The purpose is to make the best game, not to preserve the current design.

## 1. North star

Twilight of the Old World is a competitive political economy wargame with deckbuilding. The game should drive players toward large armed conflicts and the development of economies capable of sustaining them.

There must be no single correct way to build or wage war. Land powers, sea powers, highly mobile forces, fortress forces, slow-grinding trench and artillery armies, and mechanized maneuver forces should all be valid in the right circumstances and interact meaningfully with one another. These are only the military dimensions of a broader strategic game.

The game begins in peace. Players build their nations and economies, expand, develop regions, establish trade, engage in diplomacy, maintain the will and morale of their regions, and create increasingly sophisticated armies by building and upgrading regional enhancements. This development should shape the conflicts that follow.

There should be recognizable lanes and families of cards that support different strategic approaches. Common, uncommon, and rare cards introduce uncertainty, distinctive opportunities, and edges; rarity may also offer avenues for comebacks, subject to testing.

At the strategic layer, the guiding model is the fog-of-war-driven relationship in StarCraft:

- **Active defense beats aggression** by punishing attacks against prepared positions.
- **Economic greed beats active defense** by outgrowing investment in military readiness.
- **Aggression beats economic greed** by exploiting vulnerability before economic investment pays off.

Players must balance these priorities and judge when to switch between them, using scouting, diplomacy, incomplete map information, and intuition.

A player should technically be able to win through strong defense followed by economic dominance, but this should be less common than games involving substantial armed conflict. There should be genuine tension and incentive to contest territory and objectives because different nations want the same places for different reasons. One nation might need a territory to complete an estate; another might need it because it contains the richest accessible oil field.

Economic development, diplomacy, technology, and deckbuilding should not exist as isolated minigames. They should interact with the struggle for power.

## 2. War must be rational, not merely possible

The fundamental risk of a 4–8-player free-for-all is that warfare between two nations may benefit neither of them. Both exhaust resources while a third develops undisturbed. Rational players may therefore avoid war unless victory is overwhelmingly likely.

StarCraft's primarily one-on-one competitive dynamic cannot be transplanted directly: damaging an opponent in a duel improves one's relative position, whereas in a free-for-all it may improve everyone else's position instead.

Three economic principles should guide the design:

1. War is expensive to conduct.
2. Successful war can be economically profitable.
3. Remaining peaceful carries increasing opportunity costs.

Domestic growth should eventually encounter meaningful bottlenecks that further domestic investment alone cannot efficiently overcome. Expansion, trade, diplomatic concessions, and conquest can provide different solutions.

Avoid arbitrary rewards for initiating combat. Players should fight because they want something, not simply because fighting awards points. Conflict should be rational in some circumstances, not universally compulsory or always profitable.

## 3. The strategic triangle

```mermaid
flowchart LR
    A[Aggression] -->|Punishes vulnerability| G[Economic greed]
    G -->|Outgrows| D[Active defense]
    D -->|Repels| A
```

These are temporary strategic postures, not permanent civilization archetypes. The triangle should emerge from opportunity costs, timing, and imperfect information rather than explicit rock-paper-scissors combat modifiers.

| Posture | Investment | Opportunity cost |
| --- | --- | --- |
| Aggression | Mobilization, offensive armies, logistics | Domestic development |
| Active defense | Readiness, fortifications, reserves, intelligence | Economic efficiency |
| Economic greed | Industry, infrastructure, trade, research | Immediate military readiness |

### Commitment and information

If an economically focused player can pivot immediately to military readiness upon discovering an approaching army, greed has no meaningful vulnerability. Potential sources of commitment include mobilization delays, production lead times, troop deployment, infrastructure commitments, and deckbuilding inertia.

Scouting should provide enough information to make meaningful decisions without guaranteeing a perfect response. The player should have to act on incomplete information.

### The multiplayer complication: free-riding

A greedy nation may shelter behind a friendly defensive power and effectively receive the benefits of both greed and defense. This can be interesting geopolitics, provided the defensive nation has leverage to extract something in return. Protection should have a price; the triangle does not operate independently of other players' diplomacy.

## 4. Military doctrines are different solutions, not different bonuses

Military specialization should be mechanically meaningful rather than defined primarily by unconditional numerical modifiers. A mechanized army with +3 attack versus a fortress army with +3 defense is a shallow distinction.

Instead, doctrines should solve different operational problems. The following are illustrative, not finalized unit classes or rules.

| Doctrine | Strategic advantage | Structural weakness |
| --- | --- | --- |
| Land power / mass infantry | Broad territorial coverage and occupation | Vulnerability to superior concentration and firepower |
| Naval power | Control of maritime trade, coastal access, overseas projection | Limited inland control |
| Mobile warfare | Rapid concentration and exploitation of exposed territory | Difficulty holding extensive fronts |
| Fortress warfare | Denial of access, costly assaults, defensive preparation | Potential bypass or economic isolation |
| Trench, artillery, and attrition | Dismantling entrenched positions through sustained pressure | Slow operations and expensive logistical requirements |
| Mechanized maneuver | Breakthrough, encirclement, operational exploitation | Fuel and infrastructure dependence |

These approaches should interact with geography, logistics, time, and objectives, not simply other unit types. A fortress force need not defeat a mobile army in open combat if it can deny access to what matters. A naval power need not capture an inland industrial capital if it can sever the trade sustaining it.

Military superiority should be contextual. Multiple nations should be able to pursue a doctrine; geography, resources, technology, and cards can encourage specialization without predetermining it.

## 5. Orthogonal incentives make territory worth fighting over

If every nation values territory by the same metric, the map becomes a straightforward optimization problem. Different valuations create asymmetric bargaining, competing claims, and conflicts that cannot always be resolved through resource exchanges.

For example, imagine a region containing oil deposits, a railway junction, a river crossing, and a cultural homeland:

| Nation | Reason to want the region | Underlying interest |
| --- | --- | --- |
| A | Complete a homeland estate | Political legitimacy |
| B | Secure fuel for mechanized armies | Industrial necessity |
| C | Control the railway junction | Military logistics |
| D | Prevent a rival's territorial consolidation | Balance of power |

One territory creates four competing interests without four scripted events. The aim is to produce emergent geopolitical conflict.

Trade should be a viable alternative to conquest, but not a universal substitute for control. If B can buy all the oil it needs from A without meaningful disadvantages, there is little reason to invade. Ownership can provide benefits trade cannot fully replicate: reliability, strategic autonomy, denial of access to enemies, control of infrastructure, and political legitimacy. Dependence creates vulnerability.

## 6. Deckbuilding must have a clear mechanical purpose

The critical question is what drawing a card represents. In a traditional deckbuilder, a hand determines the available actions on a turn. In a civilization strategy game, established capabilities should ordinarily remain available. An armored division should not be unable to move merely because a movement card was not drawn; a factory should not arbitrarily stop producing because the hand contains diplomacy cards.

A proposed design direction is to distinguish three layers:

| Layer | Function |
| --- | --- |
| Persistent state | Territory, armies, infrastructure, technology, production |
| Baseline actions | Movement, construction, recruitment, trade, attacks |
| Cards | Operational opportunities, specialization, exceptional actions, efficiencies |

Cards might provide forced marches, coordinated offensives, emergency mobilization, industrial expansion, diplomatic initiatives, or improved defensive preparations. The deck would represent **how the civilization operates**, rather than whether it is capable of operating at all. This is a hypothesis to test, not a finalized action system.

### Candidate card families

Organize cards around strategic capabilities rather than simply unit categories. Candidate families include:

| Family | Focus |
| --- | --- |
| Industrialization | Production, infrastructure, capital investment |
| Mobilization | Recruitment, reserves, readiness |
| Maneuver | Movement, concentration, breakthrough |
| Attrition | Artillery, sieges, sustained offensives |
| Fortification | Entrenchment, defensive preparation, counterattacks |
| Maritime | Trade protection, blockade, naval projection |
| Statecraft | Diplomacy, legitimacy, intelligence, morale |

Cross-family synergies should be more interesting than collecting a self-contained archetype. A mechanized power might combine industrialization, mobilization, and maneuver cards; a naval trading empire might combine maritime, industrialization, and statecraft.

### Rarity and comebacks

The intention is for common, uncommon, and rare cards to create varied opportunities and meaningful uncertainty. Rare cards should generally grant unusual capabilities, powerful conditional effects, or build-defining interactions rather than being strictly better common cards.

Rarity and comeback mechanics should initially be evaluated separately. Unconditional recovery through random rare draws risks making losing players feel dependent on luck and successful players feel arbitrarily punished. Crisis-specific card access is an alternative worth investigating: emergency reforms, desperate mobilization, foreign assistance, defensive resistance, or political restructuring could give struggling nations options without simply handing them an advantage.

## 7. Peace should be an arms race

The game starts peacefully, but the opening should not be multiplayer solitaire, with optimized development scripts followed by an abrupt transition into interaction.

Competing border expansion, regional development, industrial specialization, trade agreements, military infrastructure, reconnaissance, diplomatic relationships, and regional morale should already shape the future geopolitical landscape.

A railway toward a neighboring border or a naval construction program can become a meaningful signal. Players should be able to react to what other nations appear to be preparing, even when intentions are ambiguous.

Peace is the period in which future conflicts are shaped.

## 8. Large armies require an economic lifecycle

The cost of building an army should be only part of its cost. An illustrative lifecycle is:

1. **Economic development:** industry, population, resources.
2. **Military production:** recruitment, equipment, training.
3. **Mobilization and deployment:** readiness, transportation, supply.
4. **Sustained warfare:** fuel, ammunition, losses, morale.
5. **Recovery or expansion:** replacements, reconstruction, strategic gains.

The nation capable of building the largest army should not necessarily be the nation capable of sustaining the longest war. Differentiating initial cost from sustained capability creates room for economic warfare, industrial specialization, resource denial, limited wars, and doctrine-specific economies.

Logistics should be heavily abstracted. Under the existing approximate two-hour session target, individual accounting for many consumables across dozens of formations is likely to create excessive cognitive load even if calculations are automated. The important strategic consequences must be legible to players.

## 9. Victory is the fundamental unresolved system

Winning conditions determine whether the desired incentives actually exist. This must be addressed before committing to detailed card or combat systems.

| Victory system | Likely risk |
| --- | --- |
| Territorial control | Early conquest snowballing |
| Economic output | Turtling, passive development |
| Military strength | Army hoarding rather than fighting |
| Capital elimination | Dogpiling and premature elimination |
| Unique national objectives | Unequal difficulty, arbitrary wins |
| Aggregate victory points | Scoring optimization instead of geopolitical behavior |

One possible direction is to let nations convert power into victory through multiple pathways that remain vulnerable to interference by other nations.

An economic powerhouse should be able to win, but its trade networks, industrial regions, resource dependencies, and political stability must remain contestable. A military powerhouse should not win simply by possessing an enormous army; it must turn that army into meaningful strategic accomplishments.

No victory mechanism has been selected by this document.

## 10. Open questions and design priorities

The first design question is:

> When two roughly equal nations go to war, under what circumstances should the winner emerge stronger relative to the nations that stayed neutral?

This should inform the economy, territorial value, combat losses, occupation, diplomacy, progression, and ultimately the victory system.

Other questions for subsequent design and playtesting:

- What domestic development bottlenecks create compelling territorial or trade dependencies?
- What makes an attack profitable without encouraging automatic aggression or runaway conquest?
- How much commitment is required to keep greed vulnerable, while making scouting and adaptation useful?
- What makes active defense sufficiently effective but not the dominant strategy?
- How do military doctrines interact through terrain, objectives, and supply rather than hard-coded counters?
- Which capabilities belong to persistent state, baseline actions, or the deck?
- How should rarity, specialization, and comeback opportunities work without undermining agency?
- How should regional morale, estate objectives, diplomacy, and trade intersect with war and economic development?
- How can these systems generate strategically complex decisions without exceeding the intended session duration?

Design and evaluate mechanics against these goals. Treat proposed solutions as testable hypotheses, not requirements. Examine actual player incentives, opportunity costs, interaction, fog of war, dominant strategies, snowballing, kingmaking, and cognitive load. Complexity is justified only when it produces meaningful decisions.

## 11. Comparative design references

Useful reference points for studying different parts of the problem include StarCraft, Dune, Twilight Imperium, Root, Scythe, Pax Pamir, Imperial, Hearts of Iron, and Dune: Imperium. These are comparative references, not an instruction to combine or reproduce their mechanics.

The highest-priority risk remains the incentive structure of multiplayer warfare. A system can have excellent doctrine differentiation, economy, diplomacy, and deckbuilding yet still devolve into a cold war in which everyone waits for someone else to make the first costly move.

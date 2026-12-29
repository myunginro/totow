# V6 — physical development designs (vertical-slice candidate)

This experiment extends the shared regional campaign in ../v6_decklab; it is
not a change to the playable Godot game. It asks whether a temporary-design
deck with permanent knowledge can change the physical nation rather than
merely price identical actions. Use the accompanying RESULTS.md as the
evidence, not as a claim of human enjoyment.

## Candidate loop

1. Forecast the actual physical bottleneck (local ore, food, oil, powered
   works, equipment reserves, freight or integration). Ordinary extraction,
   industry, repair, movement, recruitment, settlement and diplomacy remain
   available, irrespective of cards.
2. A private, context-weighted hand circulates through a bounded deck of
   unknown designs. One unused design may be retained for the next turn.
   An occasional three-offer exchange changes the deck; researching a design
   removes it from temporary circulation. Nothing depends on seating order.
3. Select an ordinary project or a specialist version of it. A package
   occupies a normal investment slot and pays for both the base project and
   the specialist feature over multiple turns. The temporary version carries
   contractor premium; a known design is always selectable under the same
   physical prerequisites. Alternatively research the design, at actual
   capacity, cash and time cost. Research can be directed; restricting it to
   the current hand is a comparative variant, not a requirement.
4. Lock all plans simultaneously, complete paid projects and re-run the
   underlying physical economy. An installed feature has no direct VP.
   It is a local, persistent, maintained, capturable and damage-sensitive
   physical asset. It changes standing only through the existing systems.
5. Use the resulting equipment, reserves, trade routes and regional output
   to underpin military and other strategic choices. Normal military orders
   are not cards; a card cannot grant an extra move, free kit or extra project.

## Tested facilities (illustrative, not a final card set)

| Design | Anchor | Actual service |
| --- | --- | --- |
| Precision workshop | factory | less paid capacity per works kit, minimum cost 1 |
| Equipment assembly | factory | equivalent for arms |
| Dry dock | coastal factory | equivalent for naval kits |
| Irrigation | food extraction | increase existing extraction, never create geology |
| Deep extraction | oil extraction | same, oil |
| Ore beneficiation | ore extraction | same, ore |
| Freight terminal | link | increased existing land-edge capacity, not permission |
| Port terminal | coastal link | increased existing sea-edge capacity, not permission |
| Reserve depot | warehouse | physical raw and manufactured storage space |
| Settlement bureau | link | one actual adjacent owned integration timer, not conquest |
| Engineering institute | factory | paid alternative local R&D host; optional acceleration for extra cash; practice discount variant |

Baseline maximum two distinct installed features per site, no duplicates,
positive upkeep .10 per active feature per turn and existing condition /
integration prerequisites. Capture transfers the site, not knowledge. Assets
cannot operate on heavily damaged/integrating sites or when upkeep is unpaid.
Actual extraction rate increases up to 30% at strength 1. A single terminal
adds 20% to adjacent edges, bounded at 40% for two endpoints. Cut routes still
have zero capacity. No new resource currency, no separate technology tree
points, no opportunity bonuses for playing cards. Numbers are placeholders.

Physical manufacturing experiment uses the existing formation template's
heavy components to vary the land upkeep split between works and arms,
conserving total demand; maritime upkeep uses naval kit. It routes heavy
recruitment kit toward works. This is aggregate equipment, NOT individual
subunit equipment losses or a complete naval logistics simulation. The
underlying single/dual/split manufactured inventory variants are compared;
do not infer that each label is a resource demanded in the UI.

## Architectural guardrails

- Keep direct projects, temporary offers, and permanent knowledge separable.
- Prefer a compact project-first surface: choose a site/project, show the
  ordinary version and applicable designs, exact incremental cost, timing,
  expected output, current route access and committed capacity.
- No arbitrary card combos, escalating percent discounts, direct VP or
  recursive acquisition. One project, one specialist installation.
- Don't confuse having a legal option with wanting to take it. Concentrate
  catalogue on physical effects that actually change a scarce constraint.
- Do not replace prior regional markets, diplomacy, military formation
  composition, institution/estate design or standing rules with card
  mechanics. No complete estate alignment or national asymmetry tested here.
- A no-card control remains mandatory. A deck that restricts tools without
  yielding useful decisions is not yet justified.

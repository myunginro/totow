# Twilight of the Old World V6.5 development

V6.5 runs on the V4 Godot campaign. Select **V6.5 · Development** under **Game version** on the title screen, then start a local or online game. **V4 · Classic** runs the V4 starter decks, Dispatch and trade rules. Continue, Load, and the online lobby read the selected version’s saves. Hosts and guests select the same version. The industrial orders use the existing hand and map, and the Goods panel shows paid projects and the last workshop results.

## Sources and baseline

| Line | Verified GitHub head | Role |
| --- | --- | --- |
| `v4-map-ui-online` | `219a1735680cbc62b7e850fc4935f9fe50852a69` | Base of `v65-development` |
| `v6-economy-lab` | `3383add445409b5ac5a77e8d67999719539b515e` | Design alpha and prototype research |
| `v6-godot` | `15e3299b92c56c7716d7b752e7c209290efa42a3` | Native supply, route and occupation reference |

Design context comes from the V4 rulebook and build notes, V5 draft, project handover, V6 philosophy and research roadmap, network7 and network8 alpha notes and catalogue, native implementation status and the expanded world bible. The world bible describes overlapping historical claims, independent kingdoms, regional industry and knowledge of the Veil that varies by place and witness. These give footholds for future survey and estate content.

- [V6.5 design alpha](https://github.com/myunginro/totow/blob/3383add445409b5ac5a77e8d67999719539b515e/context/V65_DESIGN_ALPHA.md)
- [V6 economy implementation status](https://github.com/myunginro/totow/blob/15e3299b92c56c7716d7b752e7c209290efa42a3/godot/docs/V6_IMPLEMENTATION_STATUS.md)
- [V4 rulebook](docs/rulebook_v4.md) and [V5 draft](docs/design_v5.md)

## Current rules

New V6.5 campaigns use a twelve-card order repertoire with national focus variants. Five-card hands contain paid actions, programs and policies. Territorial ownership and demographics live on the map. Movement, bilateral diplomacy and a paid capital levy remain direct actions. The Classic edition retains its original Energy and region-card loop.

The ink map keeps its field-manual presentation. The holding sidebar links the inset map to site reports with current output, residents, infrastructure, buildings, project progress and held construction orders. Map borders distinguish parcels, holdings and national frontiers. The economy overlay shows visible output, industry, construction and trade hubs. Private plant receipts stay with the owner. The flat map applies fog and selects exact order targets. Dragging a location order highlights only legal destinations and previews its cost and effect at the hovered site. Multiple quotes at a site are resolved through the sidebar after release. Card faces carry prices in the upper-left corner, with site-dependent quotes supplied by the rules when aiming. The economic ledger shows workshops, deliveries and policies. Dispatch offers three contextual opportunities. Estate rewards offer upgrades, materials and paid cards.

Four operating measures contribute up to 20 points apiece. The working benchmarks are 8 powered Works, 30 effective residents, 6 average locally attributable export and transit value over two checkpoints, and 14 secure connected land weight. Established city seats and restored Wonders count double for sovereignty. A depleted capital disconnects sovereignty. The four named Legacy accomplishments contribute 5 each and persist after losses. The default eight-round trial enters the final session after round six. A longer campaign can enter after round seven when a nation reaches 65 or when two rounds remain. The highest standing wins, with shared victory on a tie. The benchmarks are provisional.

V6.5 uses funded Settlement Charters for voluntary claims, along with existing political and wartime transfer rules. Goods move through production, freight and bilateral deals. The Classic stock exchange, automatic homesteader claims and scored peace honours are disabled. Generals and veteran specialties are assigned during resolution using the existing deterministic appointment, with no pending choice. Fully inactive Classic relic effects are excluded from new finds. Circle cards still use the shared Veil and courting costs Works plus the circle’s requirement.

V6.5 uses format 6 because these rules change how saved orders replay. New offline and hosted campaigns use `user://v65-campaign-saves`. Earlier V6.5 campaigns remain in `user://v65-orders-saves` (format 5) and `user://v65-saves` (format 4) for their respective builds. Classic keeps its prior rules and save directory. [Current play guide](docs/v65_trial.md)

## Migration register

| System | Current integration | Open work |
| --- | --- | --- |
| Campaign, multiplayer and UI | V4 Match, Orders, snapshots, seat views, ink map, drawing and assets provide the live game. An Operations desk, order families, a site construction sidebar and a separate standing sheet use the shared client. | The loopback host sealed a round with four paid orders and restored the hosted checkpoint. Verify reconnect during planning and an interrupted save. Add more readable next-round previews. |
| Geography | V4 regions, holdings, territories and mini-hexes support three political openings. Survey rewards use geography, ruins and the current Veil. | Develop alternate means of incorporation and test whether populated borders yield negotiated concessions or stall the opening. |
| Production | V6's limiting-input recipe principle applies to new plants. Staffing, morale, siege and occupation come from the existing campaign. Goods still use V4 pooled stocks and passive land yields. | Import the reviewed V6 regional graph and residual-capacity accounting into the same economy. Establish local deposits, extraction and stores, then replace pooled costs in order, food, upkeep and trade callers. |
| Industry and deck | V6.5 uses a paid order deck, focus-specific starters, programs, policies, geographic discovery and contextual Dispatch. | Move the remaining economy and recruitment orders onto real capacity. Add workload specialization, manufactured goods, paid refits, thinning and meaningful character, institution and discovery content. |
| Commerce and political institutions | Bilateral spot routes use the V6 residual-capacity rule on V4 paths, with consent, shared freight, delivered goods and real payments. Independent charters and scheduled diplomatic payments still use V4 accounting. | Connect independent treasuries and firm deliveries to the physical network. Add imports directed by charter owners, freight expansions, provenance, political trade priorities and migration. |
| Conflict | V4 simultaneous march substeps, frontage, armies, fleets, occupation and cession remain live. | Reuse footprints and playback for a real tactical trace. Make control of productive sites affect supply and standing. |
| Victory | Four 20-point operating pillars and four 5-point Legacy milestones determine the result. | Test benchmarks and the final session with people. Refine territorial connectivity and track origin by stock lot when the regional inventory arrives. |

## Verification and playtesting

The interface fixture places a farm order and opens a Machine Works project through the live sidebar in both map modes. It also checks printed prices, legal parcel highlights, hover previews, cancelled drops, and targeted survey and recruitment orders. It checks private production reports, flat-map fog, automatic general appointments, and Classic-only actions. The four-seat campaign fixture resolves all eight rounds and replays the recorded orders. A local host/client run also resolves a round of paid orders and reloads its checkpoint.

Godot 4.8 ran the V4 baseline before changes. The suite reported five failures and script errors in tests for retired Trade Pact, Renown and City mechanics and the clone checklist. The revised V4 fixtures exercise current peace, treaty breach, reputation, population scoring, battle, cloning and replay. The suite finishes with zero failures. The V6 branch's economy fixture separately matches all 16 native opening, firm-order and denial checkpoints within its original tolerance.

The V6.5 industry fixture covers the 12-card setup, target validation, major program progress, card retirement and circulation, accounting, occupation, Dispatch and private online views. It replays a serialized industrial command through the shared rules. A headless campaign-scene smoke checked the Operations desk, card families and Standing screen, then placed a paid order on an actual map target. The focused order fixture verifies that land adds no cards, a paid policy retires from circulation, and occupation denies industry while preserving Legacy. A four-human fixture played through the round-eight result without changing game state directly, used both factory programs and surveys, and reproduced its final state from JSON-round-tripped commands. The freight fixture covers bilateral consent, a shared unpaved bottleneck, Gold and goods conservation, zero payment on failure and wartime route cuts. Human pacing and enjoyment remain open. [Trial setup and rules](docs/v65_trial.md)

```sh
godot --headless --path godot --editor --quit
godot --headless --path godot -s res://tests/test_core.gd
godot --headless --path godot -s res://tests/test_v65_industry.gd
godot --headless --path godot -s res://tests/test_v65_survey.gd
godot --headless --path godot -s res://tests/test_v65_world.gd
godot --headless --path godot -s res://tests/test_v65_freight.gd
godot --headless --path godot -s res://tests/test_v65_orders.gd
godot --headless --path godot -s res://tests/test_v65_campaign.gd
```


## Matched opening comparison

The opening fixture compares three exported four-seat maps at seeds 5000–5002. The three political starts share the same territory geometry, land yields, home holdings, extraction sites and free cities. Counts below pool the openings across seeds. Neighbour and target counts cover the twelve starting seats.

| Measure | Frontier | Mixed | Established |
| --- | ---: | ---: | ---: |
| Unclaimed territories | 697 of 1,031 | 588 of 1,031 | 82 of 1,031 |
| Adjacent free settlement targets per seat | 5–13 | 3–13 | 0–2 |
| Seats with zero adjacent free targets | 0 | 0 | 11 |
| Distinct independent neighbours per seat | 0–2 | 0–3 | 1–4 |
| Direct player borders | 0 | 0 | 0 |

Frontier adds quick expansion and survey targets. The risk is repeating cheap claims without much bargaining to force a different investment. Mixed gives each seat an expansion fallback and offers some seats a nearby independent government. Established makes land scarce immediately and gives every seat at least one independent neighbour, but current diplomatic access and high annexation costs limit what those encounters can offer. Its succession pressure should be tested with actual concessions and integration before it becomes a default opening.

All three retain the same opening differences in farmland and fuel. Survey can lead into commercial or industrial cards based on the site. Route permissions, freight and shortages now decide which bilateral charters can export profitably. Direct early conflict among players calls for closer cores or shared strategic objectives, since extending neutral jurisdiction alone left direct player borders at zero. These counts measure opening structure. They do not establish how much time negotiations or claims take at a human table. Mixed is the current trial default because it preserves an immediate legal expansion option for every measured seat while retaining independent authorities.


## Bilateral freight rules

A Market or Harbour still opens a paid Caravan or Merchantman. National destinations grant access through Open Border. Third-party land requires transit consent. Ownership, occupation, hostility, embargoes and route danger can interrupt deliveries. Once the route is running, it sells surplus Grain, Fuel and Materiel from the chartering nation into unmet demand at the destination. The buyer pays 1 Gold per Grain and 2 per Fuel or Materiel, plus 1 per unit to each actual third-party transit nation. The seller keeps enough for baseline domestic needs. The buyer keeps its ordinary Gold upkeep in reserve. A sale moves stock and cash together, with zero payment for undelivered goods. Goods shows the last delivery.

A route can carry up to four units per Upkeep, further bounded by each leg. Unpaved land carries one, road two, working rail four, sea and harbour three. Shared legs and ports draw from the same residual capacity across all bilateral routes, including in opposite directions. Existing routes are processed in creation order. National stocks remain pooled. Independent destinations are still paid charters; they have no simulated buyer treasury. Scheduled diplomatic payments still take precedence without drawing freight capacity. These are remaining migration seams.

# V6 — deck architecture comparative lab (provisional)
 
This is an experimental successor to `../v6_cards`, `../v6_capabilities` and `../v6_production`. No production Godot rules changed. All cases share the lean integrated regional campaign, positive-cost projects, flexible sector allocation, basic-action fallback, physical geographically located industrial stock, freight, trade, formations and standing. In the wider audit, earlier negotiated foreign rights and specific services are switched on; actual estate politics, individually tracked unit cohorts and complete fleet manufacture remain future work. The game must not become a separate card economy.
 
## Architecture contract
 
- Simultaneous turns: private options, one snapshot, lock plans, then resolve. No player can react to another's newly chosen card in the same checkpoint. Ordinary construction, extraction, repair, recruitment, movement, scouting, diplomacy and settlement remain legal regardless of draw. Every project competes for actual effort, money, local physical eligibility, committed project funding and scarce national investment slots.
- Knowledge and an available opportunity are distinct. Known capabilities are reusable; temporary engineering designs represent access to a specialist project that the country may not yet have institutionalized. Playing a temporary design pays for a real project (with contractor premium) but does not automatically learn the design. Paid R&D adds knowledge after resolution, available next turn. No cards generate VP, free capacity, free stocks, extra orders, or recursive cards.
- Opportunity cards can change capacity/cash/time terms, actual recipe, project scope or delivery method. Keep material, site, local output, time and added cost visible together in one project UI. Never duplicate normal construction as a separate unrelated menu. A card that changes no actual decision should not exist.
- Cards should support players in weak or disrupted economies, not grant immunity to scarcity. Leave ordinary options and genuine free capacity (including choosing to leave capacity idle); no requirement to play a card. Distinguish a temporarily useless specialist hand from a genuinely blank turn.
 
## Tested lifecycle variants
 
All initial known capabilities are heavy, motor and agro (except no-card control and G_all).
 
| Mode | Description |
|---|---|
| none | Same physical production and major-project scheduling, no capability deck/R&D. Ordinary base recipes remain. |
| A2 / A2_fix | Three-card circulating known-capability deck; optional exchange of one unusable card. A2_five tests wider hand. |
| C2 | Known blueprint locked while its actual scheduled project is in progress. |
| G | All known blueprints permanently available, paid directed research. G_all begins with every capability, no acquisition cost (deliberately generous menu/optimization control). |
| H | Permanent capabilities plus a cycling six-card opportunity deck, draw three, optional replace one every third turn from three offers. |
| I | H but offer methods apply more broadly to corresponding sectors, rather than specific project types. |
| J | H with context-weighted draft and independent weighted hand sampling. Weight = 1 + bounded current fit, never zero. This is not literal no-replacement circulation. |
| K | Three offered programs; selecting one project locks that offer for the next two turns (only optional use, not forced work). Actual ongoing projects retain shared original funding commitments. |
| L | Choose at most one of three newly offered contracts each turn, no deck. L_keep can retain an unused offer in one hand slot. |
| open | All twelve project-term opportunities visible, no draft. A deliberately high-choice control. |
| T | Permanent known designs plus three weighted temporary unknown capability designs, at 12% capacity/25% cash premium. Optional market-dependent access (T_trade), not a fully executed licensing payment to the other nation. |
| U | T with paid research limited to offered designs, integrating acquisition into the opportunity loop. |
| V | U with customizable, circulating deck of six unknown designs. When permanent knowledge develops, remove that design from circulation; replace via offers. V_direct separates directed research; V_keep reserves one unused design for the next draw only; V_living weights actual legal opportunities within the cycle. |
| V_rd_offer / V_rd_relief | Direct paid research with 20% cost reduction for currently visible temporary designs, with or without shortage support slot. Positive floor; no acquired capability until full payment. |
| V_relief | V_living_keep; a shortage can replace one hand slot with a paid foundational resource/rail/repair contract, not a free action or extra draw. V_relief_open leaves R&D directed. |
 
Opportunity templates: industrial consortium, emergency major works, rail bond, resource concession, land improvement, port syndicate, public works, mobilization contracts, cash conservation, frontier survey, commercial commission, agrarian cooperative. Each changes terms on precisely one ordinary legal project (including available specialized industry and retrofit). Major-work timing alters only funding duration, not inherited construction activation or recruitment delivery. Every discount trades against cost/time; bounds prevent free work. In the initial catalogue haste sometimes cost more without reducing timing (on mundane projects); the player-style review identified this. J_prune et al. filter variants whose price/time are all no better than the identical regular action. Pruning does not remove ordinary actions.
 
Temporary designs use the existing thirteen concrete capabilities and completion semantics (actual alternative recipes, two legal infrastructure/extraction increments, one actual retrofit). They never wrap a bulk project with an additional modifier. Previously unknown designs incur contractor premium; tested equality and increased cost for sensitivity. In a true production design, availability might follow industry, local expertise, partners and universities; the current context model is only a bounded geography/heuristic proxy. All permanent research still costs real effort. Known cards are not discarded or forgotten.
 
## Evaluation
 
Use common map seeds and role policies, compare actual outputs, trade, military readiness, captures, settlement, will, mature standing, endgame crisis, readiness and stock accounting. Also inspect raw legal/affordable alternatives, collapsed groups, plausible near-best choices, card viability, use concentration, R&D, portfolio/recipe divergence, and replayability holding map and roles fixed while perturbing only card RNG. No synthetic proxy establishes enjoyment. Heuristic near-best = within 15% of best available evaluation (minimum .4), not solved optimization; raw site alternatives are not UI click counts. Initial affordability is a snapshot before competing new orders (not a guarantee that all can be funded together); excludes procurement allowance for diagnostic comparability. A2 blocked-best compares eligible hand with all known designs. Dead = visible hand but none of the relevant hand affordably usable; zero offered is a distinct condition. For terms models “card near-best” includes existing known blueprint choices, unlike T/U/V which count temporary opportunities only; do not compare as pure effect without this qualification.
 
Run normal fixed-horizon, poor opening, oil shutdown/recovery, long aggressive cheap R&D, fresh crisis, mixed seat-swapped duels, prior wider commerce modules and separate RNG perturbation. Three bounded decision-case agent reviews (not human playtests); transparent replay priorities against actual engine on turn 8, subsequent snapshots independent original trajectory. Planner may fill unselected orders heuristically; not a full agent-run game.
 
## Direction
 
Maintain known capabilities, opportunity layer and paid physical assets as separable components. Prefer real project scope/access to mere transaction variants. Finalize neither catalogue nor rarity. Prototype a visually compact map-bound project chooser: permanent work, current proposals, actual incremental outcomes and inputs, remaining slots and future commitments, choose/defer/research opportunity. Keep full direct economic/military orders. Test richer actual economic/operational outcomes (port/yard, mobilization logistics, regional route, supply/manufacturing, institutions) before growing card pools. Avoid arbitrary play bonuses, compulsory card use, duplicate discount menus, extensive card chains and gratuitous extra resource systems. No invented player enjoyment claims.

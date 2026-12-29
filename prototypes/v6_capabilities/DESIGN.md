# V6: national capabilities, sector capacity and applied R&D

Status: experimental sequel to ../v6_cards/DESIGN.md and ../v6_minimal/RULESET.md. No production Godot mechanics changed.

## Design hypothesis

Distinguish operating physical infrastructure, reusable national knowledge and ongoing projects. A capability enables a distinct project or production method. A project reserves actual economic effort for a defined duration. A physical asset produces only when viable inputs, control and routes permit. No separate card mana, tech VP, science points, or card-generated capacity. Ordinary national maintenance, claims, military commands, diplomacy, settlement and basic resource extraction do not depend on random availability.

All plans (including acquisition, R&D choices and payment commitments) are built from the same pre-resolution economy. R&D awarded after resolution, available next checkpoint; no recursive card effects. Normal direct orders keep inherited timing. Development scheduling applied fairly across architectures; major-only variant keeps mundane improvements direct and stages only major factory/retrofit/specialist projects. Prior construction time is not silently replaced: a paid scheduled factory still gets native activation time, so schedule timing is not yet final.

## Three architectures

- **A2**: public set of known blueprints; private circulating hand of 3 (5 trial); each blueprint once per planning phase. Physical ongoing project does not require the card remain in hand; drawing the card later may start another distinct eligible job.
- **C2**: all known blueprints visible except those already tied to an active project or completed during this phase. Distinct project locations, one in-flight use per capability.
- **G**: permanent known capabilities; start multiple instances in a phase if actual budget, site and national-order limits permit. No hand or active-card slot. Some experimental forms retain optional bounded upgrades.

Catalogue 13 capabilities. Initial heavy, motor and agro process capability common to all three so no special automatic basic subsidy. Three more alternative processes (precision, modular, bioprocess); bigger rail corridor, coastal port corridor, depot, commercial district, ore/oil/agriculture complexes. Standard industry, basic infrastructure, extraction and ordinary actions remain accessible. Bulk project delivers two native increments at positive 1.58x nominal capacity and 1.5x cash (capped site ceilings and validation), after paid work, rather than free production. If site captured/lost after order resolution, extra capability effect fails. Actual marine, administrative and scientific infrastructure is a future implementation area; ports/coastal links, population and advanced-output are proxy signals only.

Retrofit allows an existing factory to change its process, spending 2.3 capacity and .65 cash with scheduling. No new factory, production immediate only through next actual economy resolution; original plant continues operation during work in this model. Initial baseline factories are implicit standard in inherited engine; initial-retrofit refinement explicitly includes them, earlier sweeps retrofit only explicitly recorded recipes. These are trial values. Forecasting of relative material demand is a heuristic; churn/repeat retooling and opportunity costs are not yet solved.

## Sectorized national capacity

All variants partition **the exact same** existing gross capacity (population + realized powered industrial contribution, adjusted for food). Sector weights come from existing realized physical recipe output, productive agriculture, active population, condition and transport links. Heavy, light, naval, agriculture, civil, with optionally dedicated R&D. Naval is a proxy from active coastline/links, not actual shipyard manufacture. Civil uses population and links; naval/coastal links make a project naval in experiment. R&D proxy uses population and advanced output. Real sector development currently means building factories/infrastructure and retooling recipes; no magic purchase of abstract sector slots.

- Generic: all gross capacity flexible.
- Partial: 40% typed, 60% universal; 20%/60% typed sensitivity; strict 80% typed extreme.
- Elastic: 60% typed, 40% universal; mismatched residual capacity can be converted at 30% additional real capacity cost. The conversion loss is debited from the same gross ledger.
- Expertise: one pool; bounded sector-dependent cost multiplier [.85,1.10] based on active productive share; no typed wallets.
- Science: 40% typed including R&D; elastic-science 60% typed including R&D. This is not a separate stock or output multiplied by scientific level.
- Generic tactical work can draw from uncommitted residual sector capacity; no ability to magically use unused specialized capacity for arbitrary industrial production without conversion in hard variants. Emergency procurement uses original cap, only for actual total shortfall on ordinary actions, not to bypass typed budgets.

Candidate outcome: prefer either single pool with elastic sector efficiency or small partly specialized share. Hard budgets create unmet priorities and fewer supplied forces; more output alone does not prove better design. Show total flexible budget and context-specific warnings, not six mandatory allocation minigames. Test actual separate shipyards and unit equipment/production queues before claiming naval/industry differentiation.

## R&D as acquisition, not a science score

Three cadence/choice regimes:
1. Free private choose one of three unknown capabilities every two checkpoints.
2. Paid directed: inspect available capabilities and choose an exact applied result. Research project at controlled active capital; one in flight; consumes positive 2.4 capacity over 2 turns and .7 cash, starts using shared national order budget. Locked effort cannot pay for production, recruitment or other construction. Acquired only after full payment and resolution, no automatic points, no recursive discounts. If capital captured/unusable, sunk investment lost.
3. Paid directional uncertainty: randomly choose one candidate within each available family; options revealed before committing; player chooses direction/opportunity, not future roll. Same funding and lead time.

No mandatory spend. Cheap (1.2), costly (4.8 and three turns), different AI research valuation, one bounded upgrade (-7% for process construction, or 1.48 rather than 1.58 bulk project), different hand sizes, and exploit stress (0.6 cost, 1 turn, every checkpoint) tested. Current catalogue small; free cadence saturates all 13, a warning against free universal growth rather than proof every larger deck converges. Paid R&D preserves differentiated knowledge but may be neglected by rational short-horizon agents. Research value must come from physical processes or new functions, not its own reward track. R&D should later be connected to practice, commercial exchange/licensing, institutions, geography and selected national traits; not tested here. Existing research-tech system is replaced (knowledge=basic); no parallel technology track. Applied R&D may ultimately be ordinary capacity commitments requiring suitable project sites; dedicated scientific capacity not yet justified.

## Next design work

- Test small meaningful capabilities tied to actual shipbuilding, armaments and equipment production, port logistics and integrated regional development. No cards for moving formations or arbitrary combat bonuses.
- Separate useful investment commitments from routine construction; test pause/priority/reallocation decisions, damage, lost project sites and opportunity cost against actual materiel production/resupply. Current scheduler prioritizes oldest and auto-pauses if unaffordable; no human-controlled suspension policy implemented.
- Refine retooling logic: visible forecast of output and input mix, conserved factory count, lead time and possible downtime, discourage myopic churn. Repeated retooling cannot create assets but may waste resources.
- Compare specialist A2 with G on matched major-only scheduling and elastic capacity under human decisions. C2 has less unique rationale if real sector capacities already limit reliable concurrency. Retain optional limited contractor/organization tags only if physical systems require them.
- Calibrate complexity by real player choices, not raw generated site alternatives. Add meaningful rare opportunities, more independent player policies, hidden information, human simultaneous diplomacy and actual crisis objectives later.


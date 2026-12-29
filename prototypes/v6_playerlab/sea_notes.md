# Maritime checkpoint playtest (seed 35)

The first agent made V then J then H's rounds 5 and 9; a replacement agent
completed H at round 13. Earlier decisions and tradeoffs below are directly
observable from choices and saved menus, not the original agent's unrecorded
reasoning. The replacement only inspected H13 before submitting its final
choices. Three rounds of direct national-project selection (all own national
actions at those checkpoints), ordinary scripted military operations, all
opponent decisions and intermediate turns. Fixed 26 turns. Each plan had three
slots, and all 27 requested actions were eventually realized in their respective
checkpoints. Results are individual dependent trajectories, not human trials
or an architecture performance ranking.

| Mode | Round | Available specialist/terms | Oil shortage | Requested actions (in priority order) |
|---|---:|---|---:|---|
| V | 5 | Precision tools; Commercial district; Dry dock | 0 | Ordinary oil 24; Dry dock 27; Motor process industry 25 |
| V | 9 | Precision tools; Commercial district; Regional reserve depot | 1.04 | Ordinary oil 27, 15, 17 |
| V | 13 | Precision tools; Modular process; Commercial district | .22 | Ordinary ore 25; shipyard 27; reinforce unit 0 site 16 |
| J | 5 | Cash conservation; Industrial consortium; Port syndicate | 0 | Ordinary oil 24; Port syndicate shipyard 15; Industrial consortium industry 25 |
| J | 9 | Mobilization contract; Cash conservation; Agrarian cooperative | 0 | Mobilization contract rifles 27; ordinary oil 27; Cash conservation industry 17 |
| J | 13 | Agrarian cooperative; Cash conservation; Commercial commission | 0 | Ordinary food 25, 17; ordinary link 25 |
| H | 5 | Regional reserve depot; Land improvement; Commercial commission | 0 | Ordinary oil 24; reserve depot 24; Motor process industry 25 |
| H | 9 | Bioprocess; Port syndicate; Frontier survey program | 1.72 | Ordinary oil 27, 15, 17 |
| H | 13 | Rail corridor; Agrarian cooperative; Rail bond | 1.26 | Ordinary oil 14, 26; Rail bond link 25 |

At opening all three agents selected ordinary oil development at site 24,
while V/H had physical specialist assets (dry dock vs reserve depot) and J
used cost/financing terms. Actual maritime procurement benefits, specialized
storage, and infrastructure are distinct effects. V/H's unchanged choices
at the oil-sensitive disruption checkpoint 9 highlight how direct basic
actions preserve agency when specialist offers don't address the shortage.
J had no oil shortage at that checkpoint, so its mobilization and production
were reasonable distinct opportunities. This doesn't show that J prevented
the oil crisis: earlier automatic policies and decisions differed even before
round 5.

## Replacement agent's actual round 13 reasoning (H)

Oil deficit was 1.26 and imports were zero, with 9.15 powered industry and
25.79 cash. Site 14 had untouched oil geology 1.16 and site 26 had geology
1.07 with .6 extraction, both preferred over adding further demand. Oil
projects cost 2.3 and 1.38 capacity respectively (1 cash each); the final
project used Rail bond to improve site 25 connectivity (1.22 capacity,
1.65 cash, versus 1.56 and 1.0 ordinary). Site 25 was an industrial node
without links adjacent to four friendly sites. All three chosen projects
actually executed. Rail bond conserved capacity but cost extra money; given
high cash and continuing shortages, this was a plausible rather than
proven use. No explicit freight congestion, expected incremental output or
route improvement was visible in the menu. In hindsight no alternative
replay was conducted. I didn't start R&D because active shortage looked more
urgent and an effect estimate for the various research options was missing.
The temporary Rail corridor offered zero eligible projects; all owned sites
were coastal. This is a geographic relevance issue, not a player failing to
notice a valid opportunity.

## Observed friction

- Available individually affordable options numbered 123–172 per checkpoint,
  with 20–21 R&D items in each; even a three-card hand translated into up to
  21 site-specific instances of just one general contract. E.g. H5 Commercial
  commission had 21 options and J9 Cash conservation 18. The UI should
  group by physical objective, then target, then compare actual variants.
- General offers expose exact cash and capacity prices and duration, useful
  for sizing tradeoffs. J5 Industrial consortium took three turns vs a
  usual two, with a lower upfront slice: duration and timing matter.
- Menu lists effects for facilities (e.g. reduce paid naval manufacture
  costs) but not the actual predicted incremental effect of installing one
  in this particular site, nor recipe comparison, projected deficit
  reduction, R&D payoff, or marginal freight capacity/flow; cannot verify
  which location or specialization best serves strategy from this view.
- J's Cash conservation contract showed only food extract variants at all
  three checkpoints, despite ordinary oil/ore extract being legal. This
  matches the apparent commodity-collapsing option-generation issue in
  land case. Treat this as a prototype bug to isolate, not a deck-design
  result.
- Current snapshots do not allow explicit retained-card choice, preview
  upcoming offers, or negotiate current market access. This is not a full
  playtest of card lifecycle, diplomacy or long-term agent strategies.

## Final results

| Mode | Standing | Rank | Mean power | Mean readiness | Final will | Sites |
|---|---:|---:|---:|---:|---:|---:|
| V | 37.22 | 2 | 10.36 | 3.46 | .31 | 11 |
| J | 38.66 | 2 | 10.12 | 3.01 | .34 | 11 |
| H | 30.02 | 3 | 9.03 | 3.77 | .33 | 10 |

H retained depot+2 terminals, V retained dry dock, J had no installed
specialist assets. H's very low final standing despite stronger average
readiness is a caution, not evidence of a structural hybrid failure.
The three trajectories differed before agent control and H13 was selected
by a replacement agent. Capacity/stock residuals were no larger than
2.7e-15 and 6.6e-14. No baseline comparisons were examined here.

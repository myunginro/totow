# Iteration 6 — physical network and market research
Parent research branch c8b9f79. Original V6 work; external analytical
reference documented in DESIGN.md. No production changes. The previously
verified A/B full rule models remain reference bundles.

## Results and method
84 corrected primary campaigns: seeds 741 developed, 742 island_asym,
743 maritime, 744 eight, 745 fuel, A/B x six variants x normal; plus
matched 742/743 route cut R17-19 for each model and variant. 36 follow-up:
742/743/745, A/B x stock-first, stock market, paid reserve plan x none/cut.
120 valid completed. An earlier batch of 84 mislabeled runs was excluded:
the inherited NationsLab.network Counter overwrote the string parameter.
Corrected network_variant has direct fixture coverage. Do not use
network.jsonl from the earlier batch. Current source reproduces
validated.jsonl and followup.jsonl; added diagnostics in followup only
(stock_sold) do not alter the initial variants. The minor later .get
change avoids default-dict insertion during paid-plan preview.
All 120 campaigns conservation audited (max residual 1.1014e-13).
Baseline exact full-game parity with iteration4 holdout in one seed
and exact deterministic replay. Source copies Reliability.market ledger
body, changing only spot matching and reporting; must not claim integration
with reserve-enabled adaptive cohort. Inherited physical Access rights,
contracts, current taxes, movement, damage, project/deck and crisis rules
remain active.

Full no-cut pairs, five per model. Mean change from exact own base at
earlier ending checkpoint; power = mean actual powered output per nation,
trade = total volume per checkpoint, distance = volume-weighted number
of pooled-node edges per spot shipment, concentration = average buyer's
largest seller share (spot only, aggregate campaign), will = mean per
nation. Values are policy trajectories not isolated causal effects.

|Variant|A power|B power|A trade|B trade|A distance|B distance|Winner changes A/B|
|---|---:|---:|---:|---:|---:|---:|---:|
|Near|-.070|-.068|-.133|-.070|-.474|-.439|0/0|
|Price|+.030|+.015|-.259|-.365|-.176|-.082|0/0|
|Nodes|+.048|+.063|-.722|-.753|+1.656|+1.663|2/1|
|Reserve|-.012|-.048|-.331|-.464|+.050|+.072|1/1|
|Blend|+.023|+.051|-.081|-.187|-.059|-.011|1/1|

Near: shorter paths but no evidence a meaningful new choice. Measured
power worsens slightly in both and waste increases. A strict mandatory
nearest rule can deprive far buyer of cheap surplus for no economic
reason. Keep logistics-sensitive cheapest lawful delivered price as
control; geographic connectivity already changes actual supply. Use
distance priority perhaps only for specific requisition or protected
emergency conditions, not required defaults.

Price: lower average commodity price (-.036/-.031), lower freight
(-.031/-.015), supplier concentration (-.021/-.057), less waste
(-.279/-.260 per checkpoint); lower actual total trade, slightly more
powered output, captures increase 14->17 A, 15->18 B, not proven causes.
Reachability quote uses overlapping sources and available demand, not an
exact capacity-constrained equilibrium; snapshot per commodity, historical
buyer-rotation breaks ties, no global-market price or fabricated supply.
Demand at unfunded buyer groups with positive cash can overstate buying
power and route bottleneck capacity not fully priced. Fixed upper delivered
price preserved. Test adaptive investment and transparent price bands
before promotion. Cut B winner changes in one of two comparable pairs;
not proof of increased replayability or welfare for individual seats.

Nodes: average +26.35/+26.26 groups, more than 1.6 extra edges,
stock -2.83/-2.96 per nation, waste +1.19/+1.44, will -.053/-.056.
Power slightly increases average; partitioning alters greedy local recipe
allocation, not pure network-friction effect. More detail does not
necessarily improve all outcomes. Actual naval/geographic choke points
already represented with regional groups; baseline splits a region under
disrupted internal connectivity. Predictability and cognitive cost not
tested by automated nodes. Reject full universal per-site pool removal
as default, but investigate selectively treating ports, industrial
hubs, and vulnerable crossings as separate nodes with finite internal
links where it changes real objectives or supply reach. No new clicks
for route allocation.

Reserve: fixed automatic floor up to half actual open warehouse room
after local usage AND contracts, no invented stock; held amount logged
as cumulative retained quantity in spot stage, not necessarily actual
stored stock or marginal withheld sales. Under base/near/price cut
actor0 power changes -.065/-.042/-.140 relative no cut variant; reserve
+.154 (4 pairs, both models pooled, R17-19). Nonisolated trajectories;
no claim of resilience guarantee. All automatic reserves depress trade
and reduce average powers slightly. Do not mandate. Blend less waste
(-.333/-.609), more power (+.023/+.051), modest reduction in trade;
under cut +.065/+.073 power vs stressed base at common end.
But average observed cut loss in blend -0.104 vs own no cut. Combined
does not magically make each nation safer. The stock buffer can improve
internal insurance while reducing neighbors' supply and producer revenue;
requires explicit political choice, not blanket compulsory protection.

Concrete trajectories: seed 743 maritime, both models node variant
changes winner from seat0 to 2; normal A winner score 11.37 versus
node winner 17.46, but horizon/strategy differ. B reserve changes winner
0->1; A reserve 0->2. 744 eight blend changes winning seat 6->5 under
both A/B (A 27.61 vs 29.83; B 27.46 vs 23.67), without changing nominal
victory rule. These are geography-conditional policy sensitivities;
winner identity change is not proof of meaningful replay.

## Follow-up: physical inventory and national choices
Trade-first remains incumbent. Stock-first protects own inventory before
foreign spot and contracts. It suppresses trade by 1.565/1.540 units per
checkpoint and powered output per nation by .289/.245, three normal pairs
A/B. Local shortage drops, but utilization and procurement trajectories
may worsen; no promise of greater national welfare. Do not make
stock-first mandatory in all contexts.

Stock market: after stock-first domestic draw and firm rights, enable
actual export from warehouse stock above half real capacity and within
remaining handling rate. Only release stock required by an actual paid
transaction; debit g.stock_draw, g.reserve, and actual stored stock at
apply, no inventory duplication or fictitious transfer. Does not sell
from dormant or disconnected sites. Compare with stock-first, not
trade-first. Over three games per model and stress, stock sold A/B
1.97/2.20 normal, 3.56/3.66 cut. Added total trade per checkpoint
+.241/+.212 normal, +.155/+.132 cut. No changed winners relative to
stock-first; power per nation +.007/+.000 normal, +.002/-.011 cut.
Physical plausibility but weak strategic evidence. Retain as optional
commercial storage challenger only; do not justify new merchant deck.

Paid reserve plan: existing 1.1 work/.1 cash order, authorizes reserve
floor for its active window; only nation with active plan participates.
No new currency, no new card play. Baseline valuation unchanged.
Normal three pairs per model: +.011/+.005 power, +.093/+.103 total
trade, +.069/+.097 average stock, -.327/-.439 waste; zero winner changes.
Compared to stressed base on two same-map pairs per model, +.171/+.206
trade and nearly unchanged power; not proof of reliable crisis insurance.
Plan cut-vs-own-control pooled six pairs shows poorer actor0 power
(-.307), sample differs from four-pair original stressed base. Its
benefit is an intelligible choice to trade or store, not numerical
superiority. Need explicit unilateral player case and rival response.
No new AI investment forecast or optimal decision-making introduced.

## Recommendation for next controlled content alpha
Keep A/B playable core unchanged and test a distinct economic overlay:
1. Public map regional nodes (site inventories visible) and physical
   edge capacity including damage and access. Display owner, commodity
   inventory, domestic consumption, surplus available for sale, price,
   route limit and expected delivered amount. Actual orders are not
   manually routed, players select infrastructure, legal access and
   binding supply commitments.
2. Domestic fresh production first, actual specific rights and firm
   delivery ahead of spot, residual automatic paid spot subject to
   lawful access, money, material and freight. No forced enemy sale,
   no unrestricted foreign claim on national reserves.
3. Reachable scarcity price + clearly quoted freight (candidate).
   Show approximate bands, not false exact forecast; settlement order
   and same-window demand change can cause actual price differences.
   Baseline cheapest delivered quote retained as comparator.
4. Allow paid optional reserve protection. Compare plan alone and
   price+plan in a fresh holdout with economically adaptive policies;
   blend tested universal protection, NOT this new combination.
5. Continue considering warehouse stock exports only if physical
   inventory sale proves strategically useful. Strategic reserve
   protection and commercial stock release must be mutually intelligible.
6. Make targeted port, crossing, terminal or regional corridor physical
   improvements alter existing freight, knowledge and site productivity.
   Do not pay points for merely placing or owning links. Actual use can
   pay tolls to carrier and expand buyers' capabilities. War can target
   route or asset, trading partner can renegotiate, rival can diversify.
   Existing terminal/port designs already modify edge capacity; improve
   preview and cards rather than add a separate rail deck.

### Human teach-back cases (hypothetical, not new test results)
- Ore-rich low-industry state, industrial neighbor, third-country port:
  port operator chooses local production or develop corridor. More
  throughput increases actual fee revenue but also supplies competitors.
  Ask whether route access or idle capacity matters more; what is the
  best response for the ore seller, the industrial buyer, and the port?
- Oil-dependent industrial power near crisis: one cheap reachable
  supplier, one costly alternative. Choose existing firm term, reserve
  plan, extraction specialist or local pressure; do not let an invented
  victory reward distort these choices. Explain actual scarcity and what
  happens after embargo or route cut. Contrast A responsive and B trailing
  secured standing.
- Exporter near rival who is becoming dangerous: automatically earned
  trade revenues can be outweighed by military/industrial threat.
  Choose paid reservation, lawful sanction, diplomatic deal or shift
  own development to downstream processing. No free selective refusals
  or transaction-by-transaction negotiation. Explain trade foregone.
- Port/rail chokepoint held by rival: compare improve alternate edge,
  obtain transit pact, domestic substitution, or targeted denial. Ask
  whether holding a link without viable route actually creates benefits.
- Ask every player to identify why a transaction failed: no surplus,
  cash, legal access, congested edge, or existing obligation. If they
  cannot, default to simpler incumbent with clearer readout.

Do not select a new final economic system on these results. More valuable
near-term tests: explicit export policy with rival retaliation, corridor
investment counterfactual from same legal action checkpoint, geographic
hub vs full nodes, price+optional plan, fresh asymmetric mixed-policy
holdouts, human teach-back. No production design or player-tested claim.
No raw campaign export in this checkpoint; regenerate locally with
python network.py; python followup.py; python analyze.py; python -m
unittest -v test_network. Raw generated data preserved locally.

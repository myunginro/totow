# Cross-review — Nations designer

## 1. Nation powers that break under the other proposals (with fixes)

| Nation / power | What breaks | Fix |
|---|---|---|
| Albis: Armed Neutrality | Military's war weariness will make wars rarer, so income that depends on others' wars dries up | Tie it to Growth's pacts instead: pacts cost Albis 0 Energy; +1 Gold per round per active pact or alliance (max 3); Albis may hold 2 alliances |
| Albis: Free Companies | City-state mercenaries are cut and replaced by Military's Mercenary contract (Gold at 2× Industry, mutiny flag) | Albis hires at 1.5× and its hires don't count toward army cap |
| Ambara: Fastness | Military now has postures and Walls | +1 Walls on Ambara forts and cities; Hold in rough terrain gives +1 morale |
| Ambara: Ascetic | Economy's build costs change (tier 3 needs 2 Materiel) | Pious, Capital and Frontier tier 3 need no Materiel |
| Ambara: Clergy purge | The petition flow becomes the Diet | Championing Clergy also resolves 1 issue for free |
| Hanlin: Mandarinate | Estate tiers become Favour | +1 draw while Academy Favour ≥5. It does not use a Minister seat |
| Hanlin: Tributary | City-states gain one Patron each (Growth) | Hanlin becomes Patron at relations ≥5; each client also pays +1 Gold |
| Hanlin: Rocket Batteries | "Fuel instead of Steel" is meaningless once there are 3 goods | Build costs Gold instead of Materiel; *unreliable* |
| Kaisen: Rapid Modernisation | Military's eras are now t4, t5 and t10 | t4 units from t1, Landship and Ironclad from t7 |
| Kesselmark: Arms Exporter | Steel is merged into Materiel; Economy also suggested giving Qolla "Materiel sells +1" | Give it to Kesselmark only: Guns and Engines −1 Materiel, Materiel sells +1 |
| Morwen: Blockade | Military's Blockade mission already stops enemy routes, so Morwen's version is redundant | **Sea Lords:** a Morwen fleet may hold two missions at once, and route Gold lost by a blockaded enemy goes to Morwen |
| Novgara: Veche | Petitions now come through the Diet audience | **Three** estates come forward at each Diet (not two) |
| Novgara: Kontor | Spoilage becomes "dump at half price" | Novgara dumps at full price, and its Grain never spoils |
| Pashar: Porte | Envoy becomes Sway | Adopt Growth's suggestion: Sway +2 needs no Gold |
| Pashar: Caravanserai | Economy's routes are bilateral | +1 Gold on every route Pashar is part of. No path geometry needed |
| Qolla: Mountain Runners | Military's generic Light Infantry is already *Rough-trained*, so the variant adds nothing | Use **Silver Guard** instead: Guards from t1, upkeep in Luxuries, not Gold |
| Tarkhan: Steppe Raiders | Pillage is now generic | All-cavalry armies Pillage for 0 Energy and loot double |
| Tarkhan: Yam Relay | Military already gives +1 MP to an all-cavalry army | Surveys −2 Gold, and an army may Survey from where it stands |
| Tavaru: Wayfinding | — | Adopt Growth's version: 2 voyages in flight, voyages −1 Gold, a coast landing gives +1 Discovery |
| Tavaru: Mana | Arcane makes Court a mode with a demand and a renewal | Tavaru's Court plays need no demand (Energy still paid) |
| Vantaro: Council of Ten | Agents and Heat replace the old covert system | +1 spy cap; Heat against route partners doesn't rise |
| Vantaro: Condottieri | Mercenaries are generic now | All Vantaro mercenaries never mutiny |
| Vellaine: Grand Cru | Petitions change to the Diet's "deliver" type | Deliver-Luxuries petitions need half the amount |
| Vellaine: Salon | — | Keep. Add Growth's cultural Pull: +1 Influence in adjacent foreign regions every 3 rounds |
| Zaporova: Raiders' License | **Dead.** Military and Growth both delete the war-plan gate on neutral kingdoms | **Free Host:** conquering neutral land gives no Infamy and doesn't trigger the "recently conquered" strain |
| Zaporova: Settlers | — | Adopt Growth's version: expand takes 3 territories; may hold 3 Homestead tokens |
| Arcane-favoured nations (Columbra, Hanlin, Kesselmark, Tavaru) | Arcane warns their arcane enhancements will pile up Veil strain | Each starts with a circle rumour within 2 regions |
| Uniques | `chancery_desk` reads tiers | Now Hanlin-only; it gives +2 Security at home |

**Variants now use Military's keyword format** (base unit + 1 keyword or a cost change, available from t1). One land variant per nation. **Ship variants are cut** except Tavaru's Canoes, which is a mobility unit.

## 2. Revised table

| Nation | Pitch | Plans | Power A | Power B | Signature (choose one) | Variant | Pillar |
|---|---|---|---|---|---|---|---|
| Albis | The armed neutral | trade/build | Armed Neutrality (pacts, 1.1) | Free Companies (cheap mercenaries) | +4 Gold at peace / free Line unit | Pike Companies = Line + *Anchor* | Merchants |
| Ambara | Unconquered highland kingdom | build/war | Fastness (+1 Walls, Hold +1 morale in rough) | Ascetic Synod | +3 Gold, Clergy +1 / resolve 1 issue, +1 Renown | Synod Wardens = Line + *banish* (−1 strain where it stands, +edge vs Horrors) | Clergy |
| Columbra | Rails build the frontier | build/explore | Iron Horse (rail −1 Works, +1 reach per rail) | Manifest Frontier (expand next to rail −1, draw 1) | +3 Works and a free rail / an expansion at −2 | Rail Guns = Artillery + rail muster | Industrialists |
| Hanlin | Deepest hand, ring of tributaries | build/explore | Mandarinate (+1 draw at Academy 5) | Tributary (Patron at 5, +1 Gold per client) | Draw 2 / +2 Sway | Rockets = Artillery, Gold not Materiel, *unreliable* | Academy |
| Kaisen | Samurai who modernise overnight | war/build | Bushido (+1 morale when the smaller side) | Rapid Modernisation (eras early, first City −2) | Free Guards at war / +2 Gold, +1 Renown | Samurai = Guards from t1 + charge 0.3, +1 Industry | Crown |
| Kesselmark | Arsenal of the continent | build/war | Foundry Towns (Industrial +1 yield and +1 Works) | Arms Exporter | +3 Works / free Artillery at war | Foundry Guns = Artillery + *Breach 2* | Industrialists |
| Morwen | Rule the waves | trade/war | Admiralty (+1 per sea route, no pirates by its ports) | Sea Lords | +2 Gold and a free Frigate / +4 Gold | Royal Marines = Marines + Guards morale | Admiralty |
| Novgara | Republic of the bell | trade/build | Veche (3 estates at each Diet) | Kontor | Calm 2, +2 Gold / two lowest estates +1 | Ushkuiniki = Light Inf + *Raider*, no river penalty | Workers |
| Pashar | Firmans, caravans, janissaries | trade/war | Porte (free Sway +2) | Caravanserai (+1 per route) | Sway +2, +1 Renown / free Janissaries | Janissaries = Guards from t1 + *Drilled*, mutiny if unpaid | Chancery |
| Qolla | The silver mountain | build/explore | Silver Veins (+1 Gold per L2+ hill/mountain region, max 3) | Qhapaq Ñan (ignore terrain surcharges, +2 reach) | +4 Gold / +2 Gold, +2 Works | Silver Guard | Workers |
| Tarkhan | Strike, loot, ride on | war/explore | Steppe Raiders | Yam Relay | Free Light Cavalry / +1 Renown, +2 Gold | Horse Archers = Light Cav + *Skirmish* | Army |
| Tavaru | Wayfinders | explore/trade | Wayfinding | Mana | Free Survey / draw 1, Prepare 1 | Star Canoes = Sloop + Transport (carry 2) | Admiralty |
| Vantaro | Bankers and spies | trade/explore | Banca (interest 1 per 6 Gold held, max 3; Gold cap +10) | Council of Ten (+ never-mutiny mercenaries) | +2 Gold, +1 per route / Infiltrate free | Condottieri (all mercenaries) | Merchants |
| Vellaine | Court everyone envies | build/trade | Grand Cru | Salon (+1 Renown per Luxuries-importing partner, max 1/round; cultural Pull) | Ship best ×2, +1 Renown / calm 2, Nobility +1 | Balloon Corps = Light Inf + *Scout* | Nobility |
| Zanjar | Monsoon traders | trade/explore | Monsoon (odd rounds sea routes +2; even rounds ships +1 move) | Dhow Network (each Port = 1 slot) | +1 Gold, +1 per route / free Frigate | Dhows = Frigate, cost 3, speed 3, −1 hull | Merchants |
| Zaporova | Settlers who ride | explore/war | Settlers (3 territories, 3 tokens) | Free Host | Settle and free Militia / +2 Works, +1 Renown | Cossacks = Light Cav + *Colonial* | Army |

Pillar counts: Merchants 3, Army 2, Industrialists 2, Workers 2, Admiralty 2, and 1 each for the other five.

## 3. Total complexity — what to cut

Counted across the six documents, the proposals add roughly **40 new named rules**. A new player can't learn that many. The issues fall into three groups.

**Hard clashes that must be resolved:**
1. **"Charter"** means the plan Ledger bonus in Scoring and a coast claim in Growth. Rename Growth's to **Coast Claim**. Better still, cut it: the Discovery Ledger already rewards landing first.
2. **"Patronage"** means wonder funding in Economy and city-state Patron in Growth. Keep the Growth meaning.
3. **Works vs Industry.** Military costs units in "Industry"; Economy calls it "Works". Pick one name.
4. **Dominion milestones** differ: Growth uses 8/11/14…, Scoring keeps 12/15…. Development VP also differs: Economy pays per tier-3 region, Scoring uses milestones. Scoring owns VP, so Scoring wins both.
5. **Three map-marker systems:** Growth's Discovery tokens, Arcane's circle rumours and Arcane's Survey. Merge them into **one "?" marker** that may hide a circle, a relic, a colony site or an encounter.
6. **Infamy (Military) and Growth's relation penalties** both punish aggression. Keep one; I'd keep Infamy as the single visible number.

**Cut or defer to an "advanced rules" module:**
- **Military:** keep 3 postures × 2 approaches (drop Probe); cut the Support posture, the war-measure lanes (keep 4 cards) and the Escort fleet mission.
- **Growth:** cut the Partition/Collapse, Vassals, Buy-out and the Homestead tokens. Keep the plain −Works expand discount.
- **Economy:** cut Embargo and nationalising concessions; buying goods only from round 4.
- **Scoring:** cut Minister jealousy and the "exclusive rows" of Laws.
- **Arcane:**
  - cut the Fey Court and the Itinerant pact;
  - cut the Kaleidoscope menace;
  - cut overchannel down to a single rite type;
  - cut covert operations from 7 to 4: Steal, Dossier, Sabotage and Incite. Seed the Veil, Suborn and Assassinate go to advanced.
- **Nations (my own cuts):** no ship variants; signature cards are a single line each; no per-nation unique enhancement families beyond the 10 existing ones. The 4 new families I proposed earlier are cut.

**Teaching order:** the core game is cards, Energy, 3 goods, Settle/Sway/Conquer, postures, Ledgers and the Diet. Intrigue, the Veil and Rifts switch on from round 4 (or in game 2).

## 4. VP additions I'd drop

The proposals add about +10 VP (Economy), +6 (Growth), +5 (Arcane) and +0.5 (Military). Only Scoring's budget is internally balanced, so the other domains should plug into it. Drop:

- **Growth:** Coast Claim/Charter VP; Patronage VP (keep the Kingmaker award instead); the Dominion milestone change.
- **Economy:** the separate Trade network VP and Development VP (fold them into the Commerce and Works Ledgers).
- **Arcane:** Rift-closing VP (Renown only); relics worth **1** VP, not 2; the Intelligence first-op VP (Scoring's Dossiers replace it).
- **Military:** "Realm defended" VP and Plunder VP (Plunder keeps its loot).
- **Nations:** none of my powers grant VP directly. Novgara's third Diet estate and Vellaine's Renown are indirect boosts; watch them in sims (Novgara is the most likely to be too strong).

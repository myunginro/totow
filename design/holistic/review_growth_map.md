# Cross-review: Growth, Map & Diplomacy

Reviewer: the growth/map/diplomacy designer. I read military.md, economy.md, scoring_society.md, arcane_intrigue.md and nations.md.

## 1. Conflicts and recommended resolutions

| # | Same thing designed two ways | Resolution |
|---|---|---|
| 1 | **"Charter"** is a name clash. In scoring it means your plan's Ledger; in my proposal it is the first landing on a Far Coast. | Scoring keeps the word. My coast prize becomes **Landfall**: the first landing on a named coast gives **+2 Discovery points** (scoring's Discovery Ledger) instead of a separate VP. |
| 2 | **Deterrence:** my non-aggression pact and alliance versus military's **Infamy and Coalition**. | Use **one aggression number: Infamy** (military). Keep only my **Defensive Alliance**, which plugs into military's "Defence of an ally" war goal. Breaking an alliance or attacking a city-state you are friendly with gives +2 Infamy. Cut the non-aggression pact. Relations (1–10) stay as the alliance threshold, and they are fed by economy's bilateral routes (+1 per round) and by Sway. |
| 3 | **Casus belli:** military (claim / grievance / ally / liberation), arcane (Grievance from an exposed spy), and my "liberation casus belli when a city-state is attacked". | Use military's casus-belli list as the only one. Arcane's exposed spy is a *grievance* source. An attack on a city-state gives its **Patron** the *liberation* casus belli, plus Infamy +1 per region, as military proposes. Drop my blanket relations-penalty rule. |
| 4 | **City-states:** my Patronage; nations' Hanlin Tributary (relation ≥ 6), Pashar Porte ("allying gives an offer") and Albis Free Companies; military's Mercenary Contract; economy's neutral routes and concessions. | **Patron** (highest relations, at least 6) is the single concept. The patron benefit by city-state type is re-pointed so nothing is paid twice: **Mercantile** = a route to it counts as a rival-nation route for Trade VP; **Militarist** = units hired there (military's Mercenary Contract) cost 1.5× instead of 2× and never mutiny; **Cultural** = +1 Influence next to it. Nation powers then key off Patron status: Hanlin gets +1 Gold per patronage; Pashar's first patronage of each city-state pays the benefit twice; Albis may hire from militarists without being patron. Random offers and quests are cut, as both scoring and I proposed. |
| 5 | **Exploration:** my face-down Discovery tokens versus arcane's Survey / Expedition / Delve with Charts and reward picks. | **Arcane's design wins**: it is more complete and better at being a choice. I drop my Discovery tokens. Their Chart (settle cost −1 Works) is the bridge into Settle. Their "Colony Lead" names an uncharted Far Coast region as a voyage target at −2 Gold. |
| 6 | **Dominion:** my milestones 8…24 versus scoring's (unchanged 12…26, kept small), with the Discovery Ledger as the explorer engine. | **Adopt scoring's version.** The Discovery Ledger plus my overseas fixes are the right fix for explorers; I withdraw the Dominion change. Overseas land still counts 1.5. |
| 7 | **Access to neutral kingdoms:** military (anyone from round 4, Infamy, growing garrisons), nations (Zaporova from round 1), mine (delete the CPU gate, add Vassals). | Anyone from **round 4**; **Zaporova from round 1** (its Raiders' License); Infamy is the brake. The peaceful route is Sway → Patron → **Annex**, which applies to kingdoms too at double cost. **Vassals are cut.** |
| 8 | **Overseas cost:** my 1 Gold per cluster plus no leg loss, versus economy's admin cost (0.5 Gold per region beyond 6, new regions count double, overseas regions count double while new). | Cumulatively, explorers would pay three times over. **Overseas regions count as normal admin regions** (economy's "new = ×2" already covers them), plus **1 Gold per cluster**. Drop economy's separate "overseas ×2" clause. |
| 9 | **Nation perks:** my perk table (3.7) versus nations' rewrite (Columbra Manifest Frontier, Qolla Qhapaq Ñan, Tavaru Wayfinding, Zaporova Settlers, Pashar Porte, Hanlin Tributary). | **Nations' table wins.** I withdraw mine, except the re-pointing in row 4. |
| 10 | **"Produces nothing":** arcane (Rift regions, Sabotage), economy (shared status), military (Pillage), and mine (Unrest regions). | One shared status, **Idle**: "this region produces nothing next ledger". Unrest, a Rift and Sabotage all set it. |
| 11 | **Influence on foreign regions:** arcane's Incite ("disposition +1 with a claim") versus my Sway (b). | Incite = the covert version of Sway (b): **+1 Influence and one strain step**, no claim needed. There is one Influence number per region per nation. |

## 2. Changes I am making to my own proposal

- **Cut:**
  - the Non-Aggression Pact;
  - Vassals;
  - Buy-out of minority territories (griefable and extra rules; territory majority already drives tier caps);
  - strain rule 3 (Prestige gap; Renown is now a scoring currency spent at the Diet, too volatile for loyalty);
  - terrain Hold.
- **Defer the great-power Partition to v2.** It is a scripted event, and the neutral-kingdom opening plus annexing gives enough mid-game land. Great powers stay untouchable until round 8, as now.
- **Hold vs Pull simplified:**
  - **Hold** = 1 + (army in the region? 2) + (next to the capital? 1). Military's **Support** posture from an adjacent army also counts as army present.
  - **Pull** = the leaning nation's Influence there + 1.
- **Strains are now four:**
  - newly taken land;
  - the region's lean is at war with you;
  - unpaid upkeep, famine or admin;
  - hostile Sway or Incite.

  Military's sources plug straight in: Pillage makes the region Restless; war weariness of 7 or more makes a border region Restless.
- **Defection back to the former owner counts as scoring's Liberation** (+1 on the Conquest Ledger). Loyalty then shows up in the VP race, and holding conquests needs garrisons.
- **Colonial militia** uses military's **Militia** unit (Home Guard fits colonies).
- **Blockade = military's fleet mission.** It is the only thing that cuts a colony off.
- **Sway (c) on a rival nation is cut.** Economy's routes already raise relations by +1 per round. Sway now targets only city-states, kingdoms and foreign regions.
- **VP:** Landfall moves to Discovery points; Patronage VP goes to the Kingmaker award (scoring's Society family); Dominion is unchanged. **Net VP added by my domain: 0.**

## 3. Complexity across all proposals: what I would cut or simplify

A new player meets about 25 new nouns across the six documents. I count three visible gauges per nation (Infamy, war weariness, Favour ×5), plus Veil strain, Heat and Influence. My cuts, by domain:

**Mine.** Covered in §2. What survives:
- 4 growth verbs;
- one loyalty ladder with Hold/Pull shown on the tooltip;
- Patron;
- Alliance.

**Military.**
- The 3×3 posture/approach grid **plus** the Support posture, Probe and hidden information is the heaviest part of the whole document set. Cut **Probe**, so the attacker chooses Assault or Flank and the defender's grid becomes 2×3.
- Merge **Engineers into Artillery** (Breach + Sapper), giving 10 units.
- Keep weariness and Infamy, but show **war score as the bar between them**. Don't add a fourth number.

**Economy.**
- Cut **Nationalise**.
- Cut the simultaneous-price fallback discussion.
- Choose one: the national Works pool **or** the "Working this region gives −1" discount, not both.

**Scoring.**
- **Laws** plus **Ministers** plus **Favour** plus the **Diet** plus **Loyal Estates** is five systems for one domain. Cut Loyal Estates VP and the jealousy rule. Ship Laws as plain Policies with a supporter tag (drop the exclusive rows).
- Keep the Ledgers and the Charter: they are the clearest idea in the whole set.

**Arcane / intrigue.**
- Seven operations plus Heat plus three-band results plus Security is too much. Cut **Assassinate** and **Suborn** (5 ops); Heat simply adds +1 difficulty to a rival you targeted this round.
- The **Fey Court** loan shark is optional; cut it to issue cards only.
- Relics: hold *or* invoke is good; keep it.

**Nations.**
- Two powers, a choose-one signature card, a variant and a unique enhancement family is fine. Drop the **unique enhancement family** for v1, because it is 16 new content tables with little decision value.
- Albis's income depends on other nations' wars; use their own fallback ("+1 at peace, +1 per war elsewhere").

## 4. The VP budget

**Scoring's §3.6 table (≈27.6 VP per nation, ≈110 per table) should be the hard budget.** Every other domain's VP must land in one of its rows, not beside them. The proposals as written add about: economy +10, arcane +5 to +6, mine +6, military +0.5, nations +2 to +3. That is roughly **+25**.

What I would drop:
1. **Mine:** Landfall VP, Patronage VP and the Dominion change (all withdrawn above). **−6**
2. **Arcane:** the separate **Arcana track** and **Intelligence VP**.
   - Relics held, landmarks, the Door and Rifts closed become **Discovery Ledger points** (scoring already planned this).
   - Intelligence is replaced by scoring's **Dossiers** (one spy VP system, not two).
   - Keep "Fey Debt −1" only if the Fey Court survives. **−5 to −6**
3. **Economy:**
   - the separate **Development VP** and **Trade network VP** become the inputs of the Works and Commerce Ledgers (partner count is a better Commerce input than route milestones, so adopt it there);
   - **Wonder 3 VP** stays inside the Works Ledger cap. **−8 to −10**
4. **Military:** "Realm defended" +2 becomes a Conquest Ledger item (+1), not a new source. **≈ 0**
5. **Nations:** Novgara's Veche (pick from 2 petitions) is now just what the Diet does. Re-point it to "+1 Favour to the championed estate" so it adds no petition expected value. **−2**
6. **Scoring:** Charter steps at 3/6/9 for +2 each give 4 VP per nation. Cut **Petitions to 3 Diets' worth** if Arcana and Discovery overflow.

**After these drops the table nets ≈ +2 VP**, which is within noise. My one firm rule: no domain adds a VP source that isn't a row in scoring's table.

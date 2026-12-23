# Cross-review: military designer

I read economy.md, growth_map.md, scoring_society.md, arcane_intrigue.md and nations.md.

## 1. Conflicts and recommended resolutions

| # | Topic | Designed two ways | Resolution |
|---|---|---|---|
| 1 | **Goods** | Economy merges Steel and Fuel into **Materiel**. My units use Steel and Fuel separately. | **Accept the merge.** Artillery, Engineers, Monitor and Ironclad use Materiel. "Short of Steel" and "short of Fuel" become one rule: if Materiel is ≥30% short, *Guns* fire at half strength and *Engines* are benched. No 4th good is needed. |
| 2 | **Neutral kingdoms** | Mine: open from t4, plus Infamy. Growth: delete the CPU gate, attacks cost relations, Sway can make a kingdom a Vassal, plus a great-power Partition. Nations: Zaporova may attack from round 1. | Use **growth's rule** (open to all; attacking costs −2 relations with every friend of the victim and gives them a *liberation* casus belli). Add a turn-4 opening for everyone, with Zaporova's exception from round 1. My garrison growth and "sister regions Support" rule stay, because that is the battle side. |
| 3 | **Infamy vs grievance vs alliances** | Three diplomatic currencies: my Infamy, growth's relations and pacts, and arcane's spy *Grievance*. | **Drop Infamy.** Relations (1–10, visible) are the only diplomatic number. A casus belli is one of 4 sources: *claim*, *grievance* (relations ≤2, or a spy exposed or caught), *liberation*, or *ally* (a Defensive Alliance call). My "Coalition" is replaced by growth's liberation CB plus alliances. |
| 4 | **War goals and war VP** | Mine: goal-specific VP, Plunder VP and "Realm defended". Scoring: a **Conquest Ledger** (held 3 rounds +1, Dictated Peace +2 ×2, Liberation +1). | **Adopt the Conquest Ledger.** My peace term "Humiliate" becomes scoring's **Honours** term (the Dictated Peace +2). **Cut declared war goals entirely.** The peace menu priced in war score carries the decision without them. |
| 5 | **Mercenaries** | Three versions: mine (any unit at 2× Gold, can mutiny), growth's (a militarist Patron hires 1 unit per 3 rounds for 3 Gold), and Albis's (city-state mercenaries at any relation, −2 Gold, outside the army cap). | **One rule:** anyone may hire at 2× Gold, with mutiny. A militarist **Patron** hires at 1× with no mutiny. **Albis** hires everywhere at 1× with no mutiny, outside the army cap. |
| 6 | **Battle Mages** | Mine: costs 2 mages, ignores cover. Arcane's: costs 1 mage, +1 edge vs Horrors and Forts, 1 strain per battle. | Muster cost **1 mage**. *Arcane* = its hits ignore cover and works (which is the "vs Forts" edge) and do double damage to Horrors. **+1 strain** at the battle region each fight. Ambara's **Synod Wardens** (nations' version) replace Mages for Ambara: no circle needed, banish only. Kaisen's Onmyoji is cut. |
| 7 | **Horrors / Rifts** | Arcane needs a neutral Horror army with strength 3→6 that anyone may attack without war. | Horror = a stack of **N "Spawn" units**, N = strength. Spawn is line role: fire 0, dmg 1, shock 1.5, armor 0.5, never routs, power 1. A strength-3 Horror loses to a round-6 army of 3–4 units. Rifts give war nations the **non-player target** that the neutral buffet used to be. Arcane's rule that the army must leave the round after the Horror dies stays. |
| 8 | **"Produces nothing next ledger"** | Pillage (mine), Sabotage and Blight (arcane), and Tarkhan's loot (nations) are four versions of the same effect. | **One shared status: *Ravaged*** (the region produces nothing next ledger). Pillage = Ravage plus the raider takes the good. Tarkhan's power: his Light Horse Pillage for **0 Energy** and may hit undefended neutral land (cap 1 per army per round, as nations asked). |
| 9 | **Sieges** | Sap the Walls (arcane), Fastness (nations) and my Walls/progress model. | Sap the Walls = **+2 siege progress**. Ambara's Fastness = "can't be Stormed, only Invested", which slots cleanly into my model. Ward gives +1 defence edge. |
| 10 | **Dossier** | Arcane's Dossier gives +1 edge for 3 rounds and shows the hand; mine reveals postures. | A Dossier **reveals postures and army strengths, with no flat edge.** Information *is* the battle advantage in the posture system, and stacking edge on top double-counts it. |
| 11 | **Edge inflation** | Battle Magic, Ward, Bushido, betrayal +1, Rally, scouting, Guards storming and Mathematics of Artillery all add edge. | **Hard cap: net edge ±2 per side.** Bushido stays as a morale step; it isn't edge. |
| 12 | **National variants** | Nations: a variant **replaces** its generic role. Mine: a variant is added on top. Nations also uses different role names. | **Accept "replaces".** The names should be: Militia, Line, Light Infantry, Light Cavalry, Guards, Heavy Cavalry, Artillery, Engineers, Marines, Mages, Landship. Fixes needed: Royal Marines replaces **Marines**, not Guards. Mountain Runners' movement duplicates Light Infantry's *Rough-trained*, so give them *Raider* instead. Balloon Corps = Light Infantry + *Scout* instead of +1 edge. |
| 13 | **War measures vs Laws** | Scoring turns Conscription Act into a Law (Army/Workers). Mine had it in the Men lane. | **Conscription becomes a Law.** The Men lane becomes Levée en Masse plus Seize Private Enterprise. War measures change Favour in whole steps, as scoring specifies. |
| 14 | **Army claims** | Growth replaces them with the **Escort** (an army standing in wild land lets you Expand into it at −1 Works). | **Accept.** `army_claims` is deleted. |
| 15 | **Routes and war** | Economy: war cancels routes between the belligerents. Morwen: Blockade steals route income. | **Keep both.** Cancelled trade is now a real cost of war, and a deterrent. My Blockade mission stops routes at that port; Morwen alone also takes half their income. Economy's per-seat pirate scaling is accepted. |

## 2. Changes to my own proposal

- **Cut:** Infamy, declared war goals, Plunder VP, the "Realm defended" VP, the War Weariness issue card, Conscription as a war measure, army claims, the 2-mage cost on Mages, and Dossier edge.
- **Cut Probe.** The table becomes **Assault/Flank × Hold/Counter/Withdraw (2×3)**, plus Support. Scouting and Dossiers already supply the information Probe was for.
- **Naval missions go from 4 to 2.** **Patrol** (also escorts and intercepts landings) and **Blockade**. Commerce raiding is cut; the economy's war-cancels-routes rule already covers it.
- **Weariness, simplified.**
  - Sources: +1 per round at war, +1 per own region occupied, +1 per battle lost, +1 per Ravaged own region.
  - Effects:
    - ≥4: −1 Industry.
    - ≥7: your lowest-Favour estate −1 at the next Diet (no new card).
    - 10: forced acceptance of the opponent's peace offer.
  - Rally round the flag stays.
- **Occupation tax.** Conquered regions use growth's loyalty ladder: they carry a Lean back to the old owner, and an army present gives +2 Hold. That is where the occupation cost now lives, not in my war score.
- **Peace terms**: cede region (4), reparations (3), **Honours (4 → +2 Conquest Ledger, max 2 per game)**, disarm (3), release a vassal or patronage (2). Liberation +1 when you retake your own land.
- **Muster affinity** merges with the economy's specialty rework. Martial-type regions get the Specialty "muster here at −2 Industry, no distance surcharge". Other region tags give −1.

## 3. Complexity: cuts across all proposals

A new player currently faces roughly 30 new nouns. These are the cuts I'd make, by domain:

- **Military (mine):** the cuts in §2 above. What remains is 11 units, postures, Walls and one weariness gauge.
- **Growth:**
  - cut the **Non-Aggression Pact** (keep the Defensive Alliance only);
  - cut the **Buy-out**;
  - cut terrain Hold, as growth itself suggests;
  - make the **Partition** an optional rule in v1.
- **Economy:**
  - cut **Concession nationalisation**, and fold concessions into routes ("Invest" = +1 Gold on a route);
  - keep Embargo but not "both ways" trade on rival routes.
  - The market buy+sell, the warehouse and activation costs are good and should stay.
- **Arcane:**
  - cut the **Fey Court** in v1 (Fey Debt is just an expedition price);
  - cut the three-state Veil track (use a **fixed strain threshold of 4**);
  - covert ops go from 7 to **4**: Steal, Dossier, Incite, Sabotage. Seed the Veil, Suborn and Assassinate become rite effects or are cut;
  - simplify Security to "1 + Fort/City + army + spies at home".
- **Scoring:**
  - cut **Loyal Estates**;
  - cut the exclusive Law rows and the "Promise";
  - keep the Diet, Favour, Ministers and Ledgers.
- **Nations:** fine as structured. Signature "choose one" cards are cheap to learn.
- **Global:**
  - one "Ravaged" status;
  - one diplomatic number (relations);
  - one debt rule (each unpaid Debt or Fey Debt card is −1 VP);
  - one edge cap.

## 4. VP budget

The frame is **scoring's Ledger table**: about 27.6 VP per nation, about 110 per table. Every other domain's VP is mapped into it, not added on top.

| Addition | Verdict |
|---|---|
| Economy: Trade network rewrite (+9), Development (+5), Wonder 3 VP | Fold into the **Commerce** and **Works** Ledgers at scoring's caps. No extra. |
| Growth: Dominion milestones lowered (+5) | **Drop.** Keep scoring's 12/15/18/22/26. |
| Growth: Charters (+3–4) | Fold in as **Discovery** points (+2 each), not VP. |
| Growth: Patronage VP (+2) | **Drop.** The Kingmaker award already counts it. |
| Arcane: Arcana track (relics, landmarks, Door) | Fold into the **Discovery** Ledger, as scoring planned. |
| Arcane: Rift closing (+1 VP) | **Renown and a Glory battle win only.** No VP. |
| Arcane: Intelligence (first success per op, max 4) | Use scoring's **Dossiers** rule. Cap 2 for non-subvert nations. |
| Military: goal VP, Plunder, Realm defended | **Dropped** (§2). |
| Nations: Novgara's Veche (+2–3 via petitions) | Keep, but **cap it at +1 petition reroll per Diet.** |
| Scoring: Loyal Estates (+1.1 per nation) | **Drop.** |
| Scoring: Charter steps (+4 per nation) | Keep. It is the plan-identity lever. Petitions fall to ~4 to pay for it. |

The net change should be zero against scoring's 27.6 per nation. War's share should be about 10%, bounded by the Conquest Ledger cap and the forced-peace rule.

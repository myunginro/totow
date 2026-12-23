# Nations — holistic pass (NATIONS designer)

Confidence marks: **[H]** high, **[M]** medium, **[L]** a guess that needs a sim.

## 1. Current state

**What a nation is today** (`content.json` NATIONS, set up in `player_state.gd:115-125` and `rules.gd:68-115`):
- `perks`: flags checked with `p.perks.has(...)`. There are 19 perk ids; 16 are read in code.
- `sig`: one signature card shuffled into the starting deck (`rules.gd:113`). Its effects come from `SIGNATURE` and run through `do_effects`.
- `estates`: five estates that drive petitions (≈27% of VP).
- `favoured` + `unique`: extra enhancement families added to drafts (`rules.gd:1227`).
- `tags[0]`: changes one home region to a region type with that tag. Albis, Kaisen, Pashar and Tarkhan have no tag.
- National units (`NATION_UNITS` → `NATIONAL_LAND` / `SHIPS`): these are **added on top of** the generic roster (`military.gd:57`), not swapped in for it. Each one has a `base`, stat `mods` and flags.
- **The plan (focus) is dealt at random and is independent of the nation** (`rules.gd:71-79`). Subvert is off (`subvert_share: 0`).

**How perks work in code:**

| Perk | Where | Effect | Est. value per game |
|---|---|---|---|
| silver | economy.gd 433/533/564 | +2 Gold every round, +1 export, Fuel/Steel clearing bonus | **~40 Gold, the strongest perk** |
| ind_levelup | rules 748/1133, econ 437 | Industrial regions: +2 Works when ordered, −1 level cost, +0.5 Gold per L2+ | ~30 |
| scholars | rules 580 | +1 hand size once Academy is tier ≥1 (it is normally 3) | ~25 (an extra card almost every turn) |
| foundry_supply | econ 34, rules 1112 | +1 yield on Industrial regions; level 3 needs no good | ~15 |
| caravans (×6 nations) | econ 347 | +2 trade reach | ~5, invisible |
| route_slot (×3) | econ 328 | +1 route slot | ~8 |
| fastness (×2) | military 385 | +1.5 defender morale off open ground | ~5 (attackers win 97%) |
| ascetic | rules 1110 | Pious/Frontier/Capital need no good to reach L3 | ~6 |
| rails | rules 1145 | can build rail without Industrialists | ~6 |
| settlers | rules 1292/1505 | expand −2, free Levy on settle | ~15 for explore |
| neutrality | econ 435 | +1 Gold per round while at peace | ~12 |
| navy / sea_yield | econ 417 | +1 per sea route | ~8 |
| porte | society 281 | +1 envoy on even turns | ~2 (envoys: 1.8 plays per game) |
| festivals | rules 1605 | +1 Renown every 3 rounds if you have Luxuries | ~4 |
| cavalry | military 60 | Cuirassiers before turn 4 | ~1 |
| **free_legends, grenadiers, voyages** | **nowhere** | **dead** | 0 |

Unit flags that nothing reads: `home_guard`, `unreliable`, `explorer`.

**Estimated power tiers** (no per-civ stats exist; this is reasoned from the table above) **[M]**:
- **Top:** Qolla (silver + caravans + route slot + a 4-Gold signature card), Kesselmark (two stacked Industrial perks), Hanlin (scholars), Kaisen (four perks plus the strongest unit, Samurai at ×1.5 morale and ×1.3 shock).
- **Middle:** Ambara, Columbra, Zaporova, Pashar, Albis.
- **Bottom:** Novgara and Vantaro (**no perks at all**), Tavaru (its only perk is dead), Tarkhan, Vellaine, Morwen, Zanjar.

Signature cards range from 4 stacked effects (Free Steppe, Highland Synod) down to a single "+1 expedition" (Star Compass), and Veche Bell's "calm 9" is an outlier.

## 2. Problems (against the six criteria)

1. **Not comparable in power [H].** The spread from top to bottom is roughly 60 Gold-equivalent per game versus about 5. Two nations have nothing.
2. **Not legible [H].** Perks are invisible passive modifiers ("+2 reach", "+0.5 gold per L2 Industrial"). A player can't state their nation's identity in one line.
3. **Not integrated with plans [H].** Plans are dealt at random, so Tarkhan can be dealt "build" and its one perk (early Cuirassiers) does nothing. The reverse also fails: no nation leans away from war, which is already the over-performing plan.
4. **Not interesting [H].** Almost every perk is "more of a resource", which needs no decision. Only settlers and neutrality change what you do.
5. **Unused systems get no help [H].** City-states, circles, covert play, terrain, peace, storage and estates are the underused systems in the brief, and only porte (weak) touches any of them. Nations are a natural lever to give each of those systems 2–3 champions.
6. **National units are pure upgrades [H].** They are added on top of the generic units, so a nation with good variants gets a strictly bigger toolbox. Samurai, Janissaries and Musketeers are just better Grenadiers. Three of the flags do nothing.
7. **Clutter [M].** `caravans` appears on six nations and carries no identity. Three nations share `chancery_desk`, and four have no unique.

## 3. Proposal

### 3.1 Template (the same for all 16 nations)

Each nation gets:
1. **A one-line pitch.**
2. **Two natural plans.** At setup each nation is dealt **two plan cards and keeps one**, and at least one of the two is from its natural pair. Across the 16 nations the natural plans come to build 9, trade 8, explore 8, war 7, so war is the least supported plan.
3. **Two powers.** Each one is a rule that changes a decision (not a flat income), and each touches a *different* domain. Every power must do something under all four plans (see the flex column).
4. **A signature card.** Always **"choose one of two"**: one option leans toward the nation's plan, the other is a fallback. Cost 1 Energy, not exhausted.
5. **One unit variant that REPLACES a generic role** (the generic unit is then unavailable). Format: "+1 step in X, −1 in Y or a cost". Maritime nations may swap a ship role instead.
6. **A unique enhancement family.** Every nation has its own (four new ones are proposed).

**Power budget [M]:** each power is worth ≈ 12–18 Gold-equivalent per game *when used well* and ≈ 4–8 when the nation ignores it. The signature card is ≈ 3 Gold per play. A unit variant is a sidegrade (net ≈ 0, plus flavour). The target is the whole nation within ±10% of the field.

**Generic roles** used below. These are the military designer's names, with the current unit in brackets: Militia (Levy), Line (Conscripts), Elite Line (Grenadiers), Skirmishers (Jager), Light Horse (Uhlans), Heavy Horse (Cuirassiers), Guns (Artillery), Engine (Landship), Mages (Battle Wizards); ships: Cruiser (Frigate), Line Ship (Ship of the Line / Ironclad), Scout (Survey Sloop), Transport. A "step" means one stat step on whatever scale military adopts (today a ×1.2 mod).

### 3.2 The 16 nations

| Nation | Pitch | Natural plans | Power A | Power B | Signature card (choose one) | Unit variant (replaces) | Unique enh. |
|---|---|---|---|---|---|---|---|
| **Albis** | The armed neutral who profits from everyone else's wars. | trade, build | **Armed Neutrality:** while you are at war with nobody, +1 Gold per round for each war between other nations (max 3). Declaring war ends it for 4 rounds. | **Free Companies:** you may hire city-state mercenaries at any relation, for −2 Gold; hired mercenaries don't count toward your army cap. | *Free Companies:* +4 Gold if at peace **or** a Pike unit joins any army. | **Pike Companies** (Line): +1 armour, +1 shock step; −1 move in open terrain; upkeep in Gold only. | *redoubt* (new): entrench / Gold / calm |
| **Ambara** | The unconquered highland kingdom, pious and slow to anger. | build, war | **Fastness:** defending off open ground: +1 morale step, and your forts can't be stormed (a siege must run a full round). | **Ascetic Synod:** Pious, Frontier and Capital regions need no good to level up, and each Clergy petition you fulfil also purges 1 issue. | *Highland Synod:* +3 Gold & +1 Clergy **or** purge 1 & +1 Renown. | **Synod Wardens** (Mages): need no allied circle; can't cast offensive rites; banish breaches in their territory (the `banish` flag already exists). | *monastery* (keep) |
| **Columbra** | Rails across a continent: industry builds the frontier. | build, explore | **Iron Horse:** you can build rail with no estate, rail costs −1 Works, and each rail adds +1 trade reach (not +½). | **Manifest Frontier:** expanding into a territory adjacent to one of your railed regions costs −1 (min 1) and draws 1 card. | *Golden Spike:* +3 Works & a free rail **or** an expansion at −2. | **Rail Guns** (Guns): +1 damage step; can only muster in, or move into, railed or adjacent regions (`rail_muster`). | *railyard* (new): works / rail_free / draw |
| **Hanlin** | The examination empire: the deepest hand and a court of tributaries. | build, explore | **Mandarinate:** +1 hand size once Academy is tier ≥2 (was ≥1). Hanlin is the only nation where courting the Academy pays off this directly. | **Tributary System:** each city-state at relation ≥6 with you pays +1 Gold per round. Another nation's envoys to that city-state cut the payment. | *Imperial Examination:* draw 2 & +1 to your lowest estate **or** +2 envoys. | **Rocket Batteries** (Guns): need Fuel instead of Steel; damage is uneven (roll ±1 step per battle, `unreliable`). | *chancery_desk* (keep, now only Hanlin's) |
| **Kaisen** | The island warrior state that modernises at breakneck speed. | war, build | **Bushido:** your armies fight at +1 morale step whenever they are the smaller side. This gives defenders upset wins and answers the 97% attacker win rate. | **Rapid Modernisation:** units and ships with a date gate (Engine, steam ships) are available 3 rounds earlier for you, and your first City costs −2 Works. | *Daimyo's Call:* at war, a free Elite Line unit (Retainers) **or** +2 Gold & +1 Renown. | **Samurai Retainers** (Elite Line): +1 morale, +1 shock step (was +5 and +3 steps); +1 build cost; can't come from Call-up or levy cards. | *dojo* (keep) |
| **Kesselmark** | Smokestacks and gun foundries: the arsenal of the continent. | build, war | **Foundry Towns:** Industrial regions give +1 yield, and ordering one gives +1 Works. (This merges ind_levelup and foundry_supply and cuts them roughly in half; the −1 cost and the +0.5 Gold are removed.) | **Arms Exporter:** your Guns and Engines cost −1 Steel, and each Steel you export earns +1 Gold. Kesselmark profits from *other* nations' wars. | *Gun Foundry:* +3 Works **or**, at war, a free Guns unit. | **Foundry Guns** (Guns): +1 damage step; +1 Steel to build. | *foundry* (keep) |
| **Morwen** | Rule the waves: an island of admirals and merchants. | trade, war | **Admiralty:** +1 Gold per sea route, and pirates don't spawn in seas next to your ports. | **Blockade:** an enemy at war with you loses the income of every trade route that crosses a sea where you have a warship; you take half of it. | *Admiralty Order:* +4 Gold **or** a free Cruiser. | **Royal Marines** (Elite Line): no landing penalty (`marine`); −1 shock step on land. *Ship:* **Ironclads of the Line** (Line Ship): +1 guns step, +1 build cost. | *dockyard* (new): commission discount / route_yield |
| **Novgara** | The merchant republic ruled by its assembly bell. | trade, build | **Veche:** when one of your estates petitions, draw 2 petitions and pick one. This is the only nation that gets agency over the largest VP source. | **Kontor:** your stored goods never spoil, and once per round you may sell 1 stored good at +1 price. | *Veche Bell:* calm 3 & +2 Gold **or** +1 to your two lowest estates. | **Ushkuiniki** (Skirmishers): river raiders; no river-assault penalty; `raider`; −1 fire step. | *veche* (keep) |
| **Pashar** | The Sublime Porte: firmans, caravans and janissaries. | trade, war | **Porte:** every envoy gives +1 (was only on even turns); allying a city-state immediately gives one of its offers. | **Caravanserai:** each other nation's trade route that ends in one of your regions pays you +1 Gold per round; you may refuse a route. | *Imperial Firman:* +2 envoys & +1 Renown **or** a free Janissary unit. | **Janissaries** (Elite Line): +1 fire, +1 morale step; if you miss their upkeep they **mutiny** (reuse the Mamluk `mutiny` flag). | *caravanserai* (new; replaces chancery_desk): Gold / route_yield / envoy |
| **Qolla** | The silver mountain: rich, high, and hard to reach. | build, explore | **Silver Veins:** +1 Gold per round for each Hills or Mountain region you own at L2+ (max 3). This replaces the flat +2 and the export perks, so the income now has to be built. | **Qhapaq Ñan:** your armies and expansions ignore the movement and cost penalties of Hills and Mountains, and you get +2 trade reach. | *Silver Mountain:* +4 Gold **or** +2 Gold & +2 Works. | **Mountain Runners** (Skirmishers): ignore rough-terrain movement; `raider`; −1 armour step. | *silver_mine* (new): Gold / Luxuries |
| **Tarkhan** | Horse lords: strike, loot and ride on. | war, explore | **Steppe Raiders:** your Light Horse that enter an undefended enemy or neutral region loot 2 Gold (or 1 good) without a battle; forts and garrisons stop them. | **Yam Relay:** your armies move +1 in open or steppe terrain, and expeditions cost −2 Gold. | *Kurultai:* a free Light Horse unit **or** +1 Renown & +2 Gold. | **Horse Archers** (Light Horse): +2 fire, −1 shock step; Grain-only upkeep. | *horse_fair* (keep) |
| **Tavaru** | Wayfinders of the endless sea: the map is theirs to draw. | explore, trade | **Wayfinding** (fixes the dead `voyages` perk): voyages and expeditions cost −2 Gold, and each voyage reveals +1 region. | **Mana:** each time you play a card in a region with a circle, gain +1 favour with that circle. Tavaru is the main path to allying circles (only ~3 are allied per game today). | *Star Compass:* a free expedition **or** draw 1 & prepare 1. | **Star Voyager Canoes** (Scout *and* Transport): speed 3, carry 2, no Gold upkeep, 0 guns. | *star_pilot* (keep) |
| **Vantaro** | The Most Serene Republic: bankers, spies and Murano glass. | trade, explore | **Banca:** at the end of each round gain interest of 1 Gold per 6 Gold held (max 3), and your Gold cap is +10. Holding cash is now a real choice against spending it. | **Council of Ten:** +1 spy cap; your covert actions against nations you share a trade route with succeed one step more easily, and you may "sabotage" (destroy 1 good) as well as steal. | *Bank of Vantaro:* +2 Gold, +1 per route (keep) **or** +1 spy & draw 1. | **Condottieri** (Elite Line): upkeep in Gold only (no Grain); −1 morale step. *Ship:* **Galleasses** (Cruiser): `all_weather`, slower. | *counting_house* (keep) |
| **Vellaine** | Haute culture: wine, salons, and a court every nation envies. | build, trade | **Grand Cru:** each of your Luxuries counts double toward estate demands and petitions. Luxuries are wanted by 9 of the 10 estates, so this ties straight into Petitions. | **Salon:** whenever another nation imports your Luxuries, +1 Renown (max 1 per round). Cut off by an embargo or blockade. | *Grand Cru:* sell your best good ×2 & +1 Renown (keep) **or** calm 2 & +1 Nobility. | **Balloon Corps** (Skirmishers): +1 edge (recon), −2 armour step, needs Fuel. | *salon* (new; replaces chancery_desk): renown / patronage |
| **Zanjar** | Monsoon traders of the spice coast. | trade, explore | **Monsoon:** on odd rounds your sea routes pay +2 Gold each; on even rounds your ships move +1. This is a timing decision. | **Dhow Network:** each Port you own counts as a full route slot (not ⅓). | *Monsoon Fleet:* +1 Gold, +1 per route **or** a free Cruiser (Dhow). | **Dhow Raiders** (Cruiser): speed 3, cost 2, `raider`, −1 hull step. | *monsoon_wharf* (keep) |
| **Zaporova** | The free host: settlers who ride, riders who settle. | explore, war | **Settlers:** expanding costs −2, and settling gives a free Militia (keep). | **Raiders' License:** you may attack neutral kingdoms and militarists from round 1 under any plan. Today only the war plan may. | *Free Steppe:* settle 1 & a free Militia **or** +2 Works & +1 Renown. | **Cossack Host** (Light Horse): +1 shock step; `raider`; Grain-only upkeep; −1 armour. | *steppe_fair* (keep) |

**Cut from the game:** `free_legends`, `grenadiers` (perk), `voyages` (replaced by Wayfinding), `caravans` as a shared perk (only Qolla keeps +2 reach), `cavalry`, `festivals`, `sea_yield`/`navy` (folded into Morwen and Zanjar), `scholars`, `ind_levelup`, `foundry_supply`, `silver`, `porte`, `rails` (all rewritten above).

**Second national units are dropped:** Mountain Gunners, Highland Spearmen, Frontier Rangers, Bannermen, Onmyoji, Steam Walkers, Veche Militia, Akinci Raiders, Silver Guard, Kheshig Guard, Tattooed Warriors, Musketeers, Askari, Tachanka Carts. Each nation now has exactly one land variant, and maritime nations may also have one ship. Kaisen, Kesselmark and Hanlin lose their sources of raw military power.

### 3.3 Flex check (each power does something under every plan) [M]

- **War-leaning nations get non-war value:** Kaisen's Rapid Modernisation helps build. Tarkhan's Yam Relay helps explore. Pashar's Caravanserai helps trade. Kesselmark's Arms Exporter pays while *others* fight. Ambara's Ascetic Synod helps build. Zaporova's Settlers helps explore.
- **Peaceful nations get a war answer:** Albis has mercenaries. Morwen has Blockade. Hanlin's Rocket Batteries are cheap guns. Vantaro has the Council of Ten. Kaisen's Bushido and Ambara's Fastness are defensive.
- **Coverage of each domain by 2–4 nations:**
  - economy: Kesselmark, Qolla, Vantaro, Zanjar
  - estates and petitions: Novgara, Vellaine, Ambara, Hanlin
  - city-states: Albis, Pashar, Hanlin
  - circles and Veil: Tavaru, Ambara
  - covert: Vantaro
  - terrain: Ambara, Qolla, Tarkhan
  - navy: Morwen, Zanjar
  - storage and market: Novgara, Kesselmark
  - expansion and contact: Columbra, Zaporova, Tavaru
  - peace: Albis

### 3.4 CPU implications

`cpu.gd` currently reads only `cavalry` (line 623). Needed:
1. **Plan pick at setup:** choose the dealt plan with the highest `NATION_PLAN_W[civ][plan]` (a new table: 1.0 for a natural plan, 0.6 otherwise).
2. **One utility hook per power, as a weight on existing scorers:**
   - Albis: weight against declaring war, and a mercenary bonus.
   - Ambara: prefer to fight in rough terrain.
   - Columbra: rail value ×1.5.
   - Hanlin: envoys valued against city-states at relation 5–6.
   - Kaisen: value attacks when its side is the smaller one; build Engines early.
   - Kesselmark: export Steel.
   - Morwen: keep warships on enemy route seas.
   - Novgara: choose the petition with the best fit (reuse the petition scorer); store instead of dumping.
   - Pashar: accept routes.
   - Qolla: prefer Hills and Mountains for development.
   - Tarkhan: path Light Horse through undefended regions.
   - Tavaru: play cards in circle regions.
   - Vantaro: hold Gold toward thresholds of 6, 12 and 18; use sabotage.
   - Vellaine: keep Luxuries for estates and export the surplus.
   - Zanjar: route timing on odd rounds.
   - Zaporova: attack neutrals when strong.
3. **Remove the `p.focus == "war"`-only gate for attacking neutrals** where Zaporova's Raiders' License applies (`cpu.gd:701`).

### 3.5 Implementation notes

- In `available_units`, drop a variant's `base` role from the list (`military.gd:57`).
- Add flags: `gold_only_upkeep`, `grain_only_upkeep`, `no_callup`; implement `unreliable` and `banish` (Wardens).
- Add `NATIONS[*].plans: [a, b]` and replace the PERK ids with the new names listed above.
- Every new rule hooks a single existing function: `econ.economy_round`, `soc.petitions_round`, `soc.envoy`, `mil.resolve_battle` (morale), `expand_cost`, `available_*`, `market`/`spoil`, `intr.covert`.

## 4. Interfaces

- **Economy:** I need spoilage, the export price and the Gold cap to keep their current hooks (Novgara, Kesselmark, Vantaro). Arms Exporter needs per-good export accounting. Caravanserai needs to know where each route ends. If economy redesigns routes, Pashar's and Morwen's powers must be re-pointed to the new concept ("a route touching you" / "a route crossing a contested sea").
- **Military:** I need generic role names, a stat-step scale, the date gates (for Kaisen), a "smaller side" test in battle (Bushido) and a non-battle raid resolution (Tarkhan's looting). I give military one variant per nation with no stat stacking above +2 steps net.
- **Growth / map:** Columbra (rail adjacency), Qolla and Ambara (terrain types), Zaporova (the neutral-attack window). If growth changes when neutrals may be attacked, Raiders' License has to remain an exception to that rule.
- **Scoring / society:** **Touches VP:**
  - Novgara's Veche raises petition EV, est. +2–3 VP per game **[L]**.
  - Vellaine's Grand Cru and Salon: +3–5 Renown, and Luxuries count double toward petitions.
  - Kaisen and Pashar signature cards give Renown.
  - Ambara: petitions purge issues.
  
  If scoring rebuilds petitions (they are 27% of VP and flat), Novgara and Vellaine must be re-pointed so they stay the "estate nations".
- **Arcane / intrigue:** Tavaru's +favour per card played, Wardens' banish, and Vantaro's sabotage covert option. If arcane changes favour, Mana should be "+1 on whatever the favour action is".
- **Plans:** the "deal 2, keep 1" setup and the `plans` field. Whoever owns plans or awards must accept that plan frequencies will now track nation picks.

## 5. Offsets (how others answer each nation)

- **Albis:** stop fighting each other (or make war short), and outbid it for mercenaries with envoys.
- **Ambara:** fight it in the open, starve it, or simply don't attack; it gains nothing from war it didn't start.
- **Columbra:** contest its rail-adjacent land early, and sabotage or steal its Steel.
- **Hanlin:** send envoys to its tributaries (this cuts the payment), and target its Academy with covert scandal.
- **Kaisen:** attack with overwhelming force (Bushido needs it to be the smaller side), and race the Engine gate yourself.
- **Kesselmark:** stay at peace so its Steel has no buyers, or blockade its exports.
- **Morwen:** use land routes, build a coastal navy, or make peace.
- **Novgara:** compete for the same goods its petitions want, and spy on its stores.
- **Pashar:** route around it (decline its ports), and send counter-envoys to its city-states.
- **Qolla:** take its hills; it has no flat income any more.
- **Tarkhan:** garrison and fort the border, or keep Militia in rear regions.
- **Tavaru:** claim circles and far lands first; its powers are tempo, not combat.
- **Vantaro:** force it to spend (wars, issues), stay off its routes, and use Chancery security.
- **Vellaine:** stop importing its Luxuries (produce your own), or blockade it.
- **Zanjar:** pirates and raiders on its seas; its Monsoon timing is public.
- **Zaporova:** make wild borders costly; neutral kingdoms with walls blunt it.

## 6. Risks and open questions

1. **Numbers are guesses [L].** The ±10% budget needs a per-civ sim breakdown. Please add `winner_civ` aggregation to stats (`sim_record.gd:81` already records it) and run 16 × N games. Most likely too strong: Novgara's Veche (petitions are huge) and Vantaro's Banca. Most likely too weak: Albis if wars become rarer after the war rebalance.
2. **Albis's income depends on others** fighting. If the war redesign makes wars rarer, change it to "+1 Gold per round at peace, +1 more per war elsewhere (max 3)".
3. **Morwen's Blockade and Pashar's Caravanserai** need route-geometry concepts that may not survive the economy redesign. Those two powers are the most fragile.
4. **Deal 2, keep 1** reduces randomness and might re-concentrate players on war. The natural plans skew away from war (7 of 32 slots); if war plans rise above 30%, make war never one of the two dealt to non-war-natural nations.
5. **Tarkhan's looting** is a new non-battle action; the CPU must not grind it into a dominant war snowball. Cap it at 1 loot per army per round. **[M]**
6. **Removing 14 second units** loses flavour content; they could return later as estate-card mercenaries ("Hire Tachanka Carts") rather than standing roster.
7. **Bushido** depends on the battle designer giving defenders decisions; if battles are reworked into another model, keep the intent ("Kaisen wins upsets").

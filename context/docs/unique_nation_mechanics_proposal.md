# Twilight of the Old World: unique nation mechanics (proposal)

Dec 22, 2026 · @daniel

Each of the 18 nations gets one gameplay axis that no other nation has, on top of the shared rules. Nothing here is built yet: pick, cut or change, then I build the agreed ones.

## How to read this

- **The axis** is the new decision the nation makes every round or two. It should change how the nation plays, not just add a bonus.
- **How it works** is a first-pass rule set, kept small enough to explain on one card.
- **Cards and works** are the nation’s signature card, estate card and special building, drawn from the world bible’s player appendix and reshaped where needed.
- **Risk** names what could break: balance, CPU play, or the round staying simultaneous.
- Every mechanic resolves inside the existing simultaneous round. Choices are made in Plan and settle at Home, Ledger or Standings, with no timing reactions.

## Kingdom of Aurebor: the Princes’ Pledges

**The axis:** you don’t own most of your army. You court a handful of princes, each with a ready-made household army, and keep them happy enough to fight for you without letting any one grow strong enough to take the crown.

**How it works**

- At setup, deal 4 princes, each with a name, a temperament (Proud, Greedy, Pious, Ambitious), a rival prince, and a coveted target: a rival nation, a region or a port.
- Each prince has Favour 0 to 5 and a household army of 2 to 4 units that sits off the map until pledged.
- In Plan you can court one prince: a gift (Gold or Luxury), an office (they become a general), a marriage pact, or the promise of their coveted land after a war.
- **Pledge:** a prince at Favour 3+ can be asked to pledge. His household army appears at his seat for free and serves until the war ends or his Favour drops below 2.
- His Favour falls if his troops die in battles he doesn’t care about, if you favour his rival, or if the war ends without his coveted prize. It rises when his army wins near his target.
- **Civil war:** at Standings, a prince at Favour 0 who is Ambitious, or whose rival sits at 5, may rise. His seat territories and household army turn hostile, and your royal army has to put him down.
- **The election:** if the king dies (an event card), the princes vote with their Favour. A disappointed winner opens a succession crisis.

**Cards and works:** *Marriage Settlement* (signature: +2 Favour with one prince and a trade pact with his rival’s enemy). *Joint Command* (two princes fight together without the feud penalty). *Royal Progress* (estate card: +1 Favour with every prince whose seat you pass through). Works: *Coal Contracts* (Mill Towns and Foundries add Works, Farmland yields less Grain).

**Risk:** CPU princes need clear rules for when they rise. Pledged armies must not snowball, so cap them at one pledged prince per war plus one per 4 Cities.

## Order of Jubal Haikhor: the Brotherhood Harbours

**The axis:** a soft empire of harbours on other nations’ coasts, held together by old oaths of rescue rather than conquest.

**How it works**

- Storms, wrecks and sieges come up as sea events near any coast. Honouring an oath (rescue the crew, settle the wreck, shelter the families) costs a ship’s move and 1 to 2 Grain, and earns an **Oath Seal**.
- Spend 2 Seals to make a foreign harbour a **Brotherhood Harbour**. You may use it as your own port for supply, landings and the Waystation range rule, and it pays you 1 Gold when its owner trades. The owner may refuse, at a cost to relations.
- Inland marches use the bible’s warrants: an army far from a Harbour or Waystation eats extra Grain, and the Caravan Masters reward marches that end on a road.
- Breaking an oath (ignoring a wreck beside your fleet, or attacking a Brotherhood port) loses a Seal and 1 Support.

**Cards and works:** *Land the Stores* (signature: supply a coastal army, lay a road under it, +2 Move). *Return Cargo* (an inland army at a station brings back Gold). *Salvage Rights* (claim a wreck for Materiel instead of a Seal). Works: the *Waystation*.

**Risk:** sea events need a generator. It could share the voyage drift code.

## Haus Rang de Fre: the Ledger of Nations

**The axis:** you are the world’s bank. Lending to rivals is profitable, and their debts become leverage.

**How it works**

- **Letter of credit:** offer any nation or old kingdom a loan (4 to 12 Gold) repaid at +50% over 3 Ledgers. CPUs take loans when short.
- A missed instalment makes them a **Defaulter**. You may seize collateral: a port’s customs (their route income goes to you), a territory’s Gold yield, or one ship in harbour. Your Merchant Warships collect arrears at peace.
- **The dividend:** every 4 rounds the Shareholders meet. Pay out (Gold for Support) or reinvest (keep the Gold, lose Support). A share price track rises with paying routes and repaid loans, and falls with defaults and lost routes.
- **Bonded warehouses:** hold other nations’ unsold goods for a fee; they come back if a blockade hits them.

**Cards and works:** *Letter of Credit* (signature). *Buy Out a Partner* (clear a Debt Due or gain Shareholder Support). *Call in the Loan* (demand full repayment now; refusal is a default). Works: the *Bonded Warehouse*.

**Risk:** player loans need a simple accept or refuse UI, and the CPU must not take loans it can’t repay.

## Gyomori Tal’ad: the Spiral Works

**The axis:** the land is fuel. You can burn your own territory for enormous output, then pay to reclaim it, or watch it die.

**How it works**

- Build Spires on hill or mountain towns. A Spire can **overwork**: +3 Works this round, and one Waste mark on a neighbouring territory you own.
- At 2 marks a territory loses 1 of each yield. At 3 it becomes **barren**: no yield, ash on the map, and a hard place for anyone to farm. Waste stays when land changes hands.
- **Water rights:** each overworked round the Spire Wardens want 1 Grain, or the marked land turns Restless.
- **Reclaim:** spend Materiel to remove marks. A territory fully reclaimed becomes Verdant for 3 rounds (+1 Grain).
- Spires grow: a Spire that overworks 3 times gains a tier and adds +1 Works permanently.

**Cards and works:** *Night Shift* (overwork a Spire twice). *Reclaim the Slope* (signature: remove 2 marks). *Ventilation Shaft* (a Spire ignores the Wardens for one round). Works: the *Spire*.

**Risk:** barren land should show on the map: ash-grey territories in the field-manual style.

## Kahedriya: the Moving Granary

**The axis:** grain is your army, your diplomacy and your borders. Settlement parties carry the harvest outward, and seed sent abroad wins foreign farms over.

**How it works**

- **Settlement parties:** a Harvester can lead a party (Harvester + 2 Militia + 3 Grain) that walks to unclaimed land and founds a farm commune: a free Expand of 3 to 5 mini-hexes centred on the party.
- **The fourth furrow:** in Plan, send seed (2 Grain) to a visible foreign farm. It gains a Kin marker. A territory with 2 Kin and any Unrest may defect to you at Intrigue.
- **The Sisterhood’s tithe:** a hungry army costs Support. A full granary at Ledger (4+ stored) gives +1 Support and lets the first Militia muster raise two.
- **One blessing each:** a Harvester may spend 1 Veil once to double one farm’s Grain, the nation’s only sanctioned magic.

**Cards and works:** *Call the Faithful* (signature: two Militia for 1 Works and 1 Grain). *Open the Granary* (Calm two territories). *Witnessed Claim* (a Harvester turns a Kin territory’s Grain into your stock for a round). Works: the *Common Granary* (+3 Grain storage, Kin spread +1 range).

**Risk:** defections must stay rare. Cap them at one per 4 rounds, and an army in the territory blocks them.

## Abnite Kingdom: the Undying Court

**The axis:** keeping a golden age aloft. Your cities float on old machinery that must be paid for, while a decadent court clogs your hand and your culture sways the old kingdoms.

**How it works**

- **Moorings:** each chained city needs a mooring territory nearby and 1 Materiel a round. While paid and unoccupied, the city can’t be stormed (sieges still work). An unpaid mooring drops its protection, and a lost mooring sends the city lurching: −1 tier.
- **Decadence:** you start with 2 Decadence issues. Court cards and Renown gains add more, and Court Patronage clears them.
- **The court season:** each round in Plan, give the season to one of four court parties (Painters, Engineers, Priests, Generals). Each gives a small bonus and annoys one other party. A party ignored for 4 seasons stages an intrigue (a Decadence card or a lost mooring payment).
- **Cultural export:** send an artist (2 Gold, 1 Luxury) to an old kingdom for +2 relations, and to a rival for +1 Summit vote against them next Summit.
- **The Old King** holds the first Minister seat forever. If the capital falls, he dies: lose all court bonuses until a successor is crowned.

**Cards and works:** *Court Patronage* (signature: remove Decadence or gain Renown). *Emergency Levy* (Materiel now, Decadence later). *The King Receives* (a foreign envoy gives a trade pact and Renown). Works: *Mooring Winch*, *Hanging Battery*.

**Risk:** Decadence needs to sting without wrecking the hand. Keep it at 3 issues at most.

## Peoples of the Ascended Emperor: the Programs of the Great See

**The axis:** the state runs on programs. You choose one each round, and you grow the library by sacrificing your best generals to the machine.

**How it works**

- **Programs:** start with Harvest (+3 Grain), Fortify (+1 works level to entrenched armies) and March (+2 Move to one army). Running a program costs nothing, but you can’t run the same one twice in a row without an Encoding Engine.
- **Ascension:** a veteran general can be encoded at Standings. Lose the general, gain one new program for good: Census (+1 Gold per City), Foundry (+2 Works), Doctrine (+1 edge for one army), Seal (+2 Security), Survey (Chart a territory). Refusing Ascension costs 1 Support.
- **Automata:** Clockwork units need no Grain but take 1 Materiel per pair. Unpaid ones freeze in place, and a frozen machine caught alone is destroyed.

**Cards and works:** *Consult the Great See* (signature: run the program twice). *Copy the Roll* (put the signature back on top of the deck). Works: the *Encoding Engine* (University Towns).

**Risk:** the program library must stay short and readable. Five to eight programs at most.

## Adrora Coalition: the Treaty Assembly

**The axis:** unity against technology. Opening the sealed vaults of your lost continent gives you machines no one else has, but every vault opened without consent cracks the coalition.

**How it works**

- **Member peoples:** each of your regions is held by a member people with its own treaty. Your Grip is weaker everywhere (−1).
- **Hosting the assembly:** in Plan, name a host region. It gets +1 Grip, and a Restless host that you protect gives +1 Support.
- **Three sealed vaults:** each vault offers a choice of one lost machine: a Loom (+1 Works in a town), a Pylon (+1 Wall), a free Thunder Cannon, a Tide Engine (+1 Move to ships), or a Seed Bank (cure famine). Opening a vault with consent costs 1 Luxury per member region nearby; without consent it costs 1 Support and 1 Grip everywhere for 3 rounds.
- **Patronage of the old kingdoms:** each patron kingdom gives +1 Gold on your route to it, or lends you a Militia.
- **The Bronze Leviathan:** your refugee flagship starts half-repaired. Refit it once for Works and Materiel; you can never build another.

**Cards and works:** *Unseal the Vault* (signature). *Ratify the Settlement* (Calm the host, +Gold when all seals are gone). *Ark Memory* (once a game, re-roll a vault’s offer). Works: *Loom*, *Pylon*.

**Risk:** vault rewards must feel special but not decide the game. Each is once per game, for this nation only.

## Qolla: the Timetable

**The axis:** you run a railway. Each round you choose whether it carries freight or armies, and your engineers build other nations’ lines for money and secrets.

**How it works**

- **Common gauge:** rails connected to your capital form the network. Each connected Foundry adds Works, and an army starting on it travels its first 4 rail hexes free.
- **Freight or army priority:** in Plan, freight pays 1 Gold per 2 connected territories (up to 3) and stops free movement; army priority moves every army free. A network cut off from a Foundry it served costs Support.
- **Foreign contracts:** offer to lay rail or a bridge in a rival’s land (they pay Gold, you pay Works). You keep a **survey** of that territory: +1 edge against them there, and permanent sight of the line.
- **Null Engines:** a stationed engine makes hostile rites within 3 hexes fail; each blocked rite charges your guns.

**Cards and works:** *Lay Track* (signature: rail on two territories). *Calculated Barrage* (a gun cancels the defender’s height edge). *Foreign Contract* (offer a line to a rival). Works: the *Junction* (+1 Works per connected Foundry beyond two).

**Risk:** the contract offer needs a simple accept or refuse for players. CPUs accept when the line serves them.

## Pashar Empire: Canals and Locks

**The axis:** you reshape the map’s water. New canals carry boats and trade inland, and the locks decide whose trade gets through.

**How it works**

- **The canal office:** at Home, cut a canal through an owned territory beside water. Canals become navigable sea hexes for your boats and routes. A Market Town on a canal pays +1 Gold, and a canal town can become a Canal City.
- **The lock vote:** each Plan, open the locks (+1 Gold on your first two water routes) or close one canal to foreign traffic. Closing a working route costs Support.
- **The bazaar network:** your merchants report prices at every landing. Once a round, learn the army count in any territory on a water route you trade on.
- **Moats:** your Iron Burrowers can dig a moat (+1 Wall) in a river territory.

**Cards and works:** *Dig the Cut* (signature: a canal for 2 Works, or a moat). *Whispers in the Bazaar* (spy report plus +1 Pressure on your next operation). *Close the Locks* (shut a canal to everyone for a round). Works: the *Lock*, the *Canal City*.

**Risk:** canals edit the map, so the renderer and the mini-hex grid need a “water hex” flag that can change mid-game.

## Amoridad: the Grid

**The axis:** you build and defend a power grid. Copper pillars catch the storms, wires carry the charge, and you spend it on factories or on war.

**How it works**

- **Pillars and wire:** build Pillars on open plains, then wire territories to the capital. Each connected Pillar gives 1 charge at Home, or 2 in storm rounds (4, 8, 12, 16, 20, 24). Store up to 6.
- **Priority:** in Plan, civil priority turns charge into Works (+1 each, up to 2) and Grain. Military priority lets wired armies spend a charge for +1 edge.
- **Field capacitors** carry one charge off the grid with an army.
- A captured Pillar stops for both sides until retaken: enemies will aim at your wires.

**Cards and works:** *Ride the Storm* (signature: +2 charges, or fill to 6 in a storm round and burn out a pillar). *Wire the Valley* (two territories wired free). Works: the *Pillar*.

**Risk:** the grid should show on the map: copper lines between wired territories.

## Savona: Masks of Office

**The axis:** politics as theatre. Your hidden office changes each round, you sell warships to your own rivals, and your carnivals walk into foreign towns without a war.

**How it works**

- **The mask:** each Plan, pick an office in secret (Shipwrights: +1 Materiel at a Harbour; Patrons: +1 push to Propaganda; Duellists: +1 edge to Guards; Smugglers: sell Luxuries under blockade). Rivals see only that the mask changed.
- **Shipwright contracts:** your first ship each round costs less. Instead of launching it, sell it to a rival for an agreed price. The buyer gets its own equivalent hull.
- **Carnival troupes** move through peaceful foreign land without declaring war. Each one adds a push to the towns around it; two pushes and Unrest make a town lean to you.
- **Hidden votes:** at a Summit, only Savona’s side totals are revealed, never its own vote.

**Cards and works:** *Grand Carnival* (signature: Calm a town and push a foreign one). *Smuggled Silks* (sell a Luxury outside the market cap). *Unmasking* (expose a rival’s hidden plan for a round). Works: the *Opera House* (troupes recruited here move +1).

**Risk:** selling ships to players needs an offer UI. CPUs buy when the price is below their own cost.

## Lords of Sirepis: the Dying Pacts

**The axis:** a fixed, shrinking budget of otherworldly favours, spent before the Veil runs dry, and a peasantry squeezed for rent.

**How it works**

- **Six Favours, never replenished.** Spend one to turn a lost battle into a draw, cancel a hostile rite, call a Bound Horror for three Ledgers, or make a treaty-breaker pay. At 0 Veil the beings die: unused Favours become 1 Renown each.
- **Estate dues:** when a territory Produces, you may demand +2 Gold (it becomes Restless, +1 Support with the lords), or remit dues on a Restless one (no yield, Calm it, −1 Support).
- **The counting room:** taxed counties feed the lords but breed rebellion. A rebellion costs Support, and the Rent Levy loses its home bonus there.
- **Pact-holders’ road:** spend 4 Favours, or close 2 Rifts.

**Cards and works:** *Ancient Right* (signature: spend a Favour, a lost battle becomes a draw). *Old Debts* (take Gold from a treaty-breaker). *Summon the Bound* (call the Horror). Works: the *Gallows Fort* (+Grip in a taxed county).

**Risk:** a Favour-saved army can feel unfair. Show the Favour count publicly so rivals can plan around it.

## Khasadar: the Archive

**The axis:** knowledge as an economy. You steal rivals’ inventions to fill your archive, or sabotage their factories to keep the world backward.

**How it works**

- **Vaults of Lore** at University or Cathedral towns either add Works or file a Record each round. Spend 2 Records for 3 Works or an extra draft card. Store 4.
- **Acquisition or suppression:** in Plan, acquisition files a Record on each successful Steal. Suppression gives +1 Pressure to Sabotage and +1 Support on success.
- **Exposure** costs 1 Support, and a rival who catches your agents gets a Grievance.
- **Rationed rites:** your rites strain the Veil less. When the Reserve falls below a quarter, your Vaults produce more, because you hoarded what others burned.

**Cards and works:** *Close the Works* (signature: two spies sabotage a foreign Foundry or fleet). *Seal the Archive* (+2 Security, and a failed enemy operation files a Record). *Index of Heresies* (block one rival’s next development). Works: the *Vault of Lore*.

**Risk:** covert play is invisible to the victim. Make sure sabotage shows up in their log.

## Hierarchy of Dyspek: the Selectives

**The axis:** planning one round ahead. Every round you commit next round’s cohort to labour, service or the army, and the Speakers reward plans kept.

**How it works**

- **Cohorts:** in Plan, assign next round’s cohort: labour (+2 Works), service (Calm a territory), infantry (a muster discount), or schooling (+1 draft option). Keeping the plan gives +1 Support; changing it at Home costs 1.
- **Terraces:** a City can rise into a Terrace (+2 Works and soma). Soma calms towns or steadies an army.
- **The chemical telegraph:** within 3 hexes of a Speaker Spire your armies change formation instantly, and armies can be twelve units strong.

**Cards and works:** *Speaker’s Order* (signature: soma for morale or calm). *Raise the Terrace* (a Spire or Terrace discount). Works: *Terrace*, *Speaker Spire*.

**Risk:** the plan-ahead choice needs a clear UI slot, the next-round cohort, so players don’t forget it.

## The Mari Dorion: the Last Hunts

**The axis:** riders for hire and the dream of one chief. You sell your scouts to other nations, hunt the last great beasts, and race to unite the clans under a High Chief.

**How it works**

- **Scout contracts:** in Plan, offer a Scout to any nation for 3 Gold. It leaves the map and gives their army +1 edge in its first battle. A contract can’t be used against you.
- **The last hunts:** at setup, 3 quarry markers sit in the wilds. Reach one with a Scout or Light to claim a trophy (+1 Support). Markers vanish in rounds 6 and 12.
- **Reunification:** hold 2 Cities and earn 3 honours (trophies or two contracts each) to crown a High Chief. For the rest of the game, all your mounted units get +1 Move and the clans never raid.
- **Old roads:** a Pasture linked by road to your nearest City pays +1 Grain and +1 Gold.

**Cards and works:** *Raise the Standard* (signature: spend a trophy to Calm two territories, +1 Renown). *Remount Fair* (+2 Move to a mounted army, or Gold per Pasture). Works: the *Remount Station* (mounted units heal and resupply).

**Risk:** contracts help rivals. Cap them at one per round, and the buyer can’t target the Mari Dorion.

## The Crowns of Delavresse: Fervour and the Directorate

**The axis:** revolutionary momentum. Victories fill the ranks with volunteers, but the generals who win them grow popular enough to threaten the republic.

**How it works**

- **Fervour (0 to 5, public):** +1 for your first win each round, −1 for a defeat or a famine. At 4+ your Militia fight better and cost less; at 0 the assemblies demand peace (−1 Support each round at war).
- **Conversion orders:** in Plan, civilian work (+Grain and Gold at a Mill) or military work (+3 Works for infantry only). One Line muster can raise a second Line cheaply.
- **The popular general:** a veteran general at Fervour 4+ gains Acclaim each victory. At 3 Acclaim, the Directorate must choose: honour him (+1 Renown, but a coup roll each Standings) or recall him (lose the general, −1 Fervour).
- **General levy:** spend 2 Fervour for three Militia spread across your towns.

**Cards and works:** *General Levy* (signature). *Public Assembly* (buy Fervour and Calm a Mill Town). *Purge the Generals* (remove all Acclaim; −1 Fervour, +1 Support). Works: the *Arsenal* (military work also builds a gun).

**Risk:** the coup roll must be visible and rare, at about 1 in 6. The tension is the point.

## The Confederated Holds of Vask: Wings and Licences

**The axis:** air power, and whether to sell it. Your aircraft see and strike over mountains, and every licence sold abroad funds your workshops while arming a rival.

**How it works**

- **Aerodromes and the Aerokorps:** one aircraft per field. Each round, one sortie within 4 hexes: a survey (chart a territory) or spotting (+1 edge to one friendly army there). Enemy batteries near the target ground the plane.
- **Captains for hire:** three named dirigible captains, each with a specialty (survey, spotting, privateering). Low flight reaches 5 hexes and faces batteries; high flight reaches 9 and risks losing the ship on a 1 in 6.
- **Export licences:** sell a licence to a rival for 4 Gold. From round 8 they may build one aerodrome and one aircraft of their own. A sale pleases the Merchants and angers the Diet.
- **Mountain workshops:** a region with a Mine and a Mill adds Materiel and Works.

**Cards and works:** *Captain’s Charter* (signature: hire a dirigible for two flights). *Survey Appropriation* (chart a mountain or repair a plane). Works: the *Aerodrome*.

**Risk:** aircraft are a new unit class: they need their own map marker and a simple sortie order.

## Open questions

- **Three need offers between players.** Haus loans, Savona ship sales and Qolla contracts all need a simple offer, accept or refuse step inside the round. Build that once and share it?
- **Three edit the map.** Gyomori’s barren land, Pashar’s canals and Amoridad’s wires all change what the map shows. Is that a feature to lean into?
- **Aurebor’s princes** are the most complex. Should a prince’s household army appear on the map before he pledges, so rivals can see the threat?
- **The bible’s playtest rules** are mostly kept as cards and works. Where this proposal departs from them (Jubal’s harbours, Abnite’s court season, the Ascended program library, Delavresse’s coups, the Mari Dorion High Chief), say if you’d rather keep the bible’s version.
- **Build order:** I’d suggest starting with Aurebor, Qolla, Amoridad and Kahedriya. They touch the most existing systems, so they test the hooks the others will need.

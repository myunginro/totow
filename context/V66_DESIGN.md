# Twilight of the Old World: V6.6 design

**31 December 2026. First full draft, for iteration.** Every number is a starting value for playtests, not a tested result. Nothing here is built yet.

V6.6 replaces the V6.5 rules. It keeps the map generator, the mini-hex grid, the ink look and the online/replay foundation. Everything else may be refactored.

Contents: [1 The game](#1-the-game-in-one-page) · [2 Map](#2-the-map-what-exists-where) · [3 Economy](#3-economy) · [4 Links and supply](#4-links-and-supply) · [5 Trade](#5-trade) · [6 People](#6-people-mood-and-migration) · [7 Growth](#7-claiming-and-maturing-land) · [8 Deck](#8-orders-and-the-deck) · [9 Cards](#9-card-pool) · [10 Politics](#10-estates-policies-and-reputation) · [11 Diplomacy](#11-diplomacy-and-independent-peoples) · [12 War](#12-war) · [13 Sea](#13-the-sea) · [14 Knowledge and Veil](#14-knowledge-wonders-and-the-veil) · [15 Standing](#15-standing-legacy-and-the-ending) · [16 Nations](#16-four-test-nations-and-the-opening) · [17 Round](#17-the-round) · [18 Interface](#18-interface-and-map) · [19 Risks](#19-risks-and-what-to-watch) · [20 Decisions](#20-decisions-for-you)

---

## 1. The game in one page

You lead a nation through eight rounds at the end of the magical age. You are rich in one thing and dangerously short of another. **How you solve that shortage shapes your game:** buy it, settle it, take it, or change your industry so you no longer need it.

Each round you draw five cards and carry out **three orders**. Cards start things. What you build stays on the map and keeps working without a card.

| North star | How V6.6 serves it |
|---|---|
| War is a means to power | You fight for a named aim. Winning gives you land, transit or payments. Battles themselves score nothing. |
| Peace and trade are viable | Trade needs no card. Both partners gain Commerce when goods are used. |
| No superior economy | Every nation starts with a different surplus and shortage. Each shortage has several answers. |
| Preventive-war window | Land and plants mature in visible stages. Rivals can see what is coming. |
| Defence, greed, aggression | People, Works and three orders are shared by armies, forts and industry. |
| No runaway snowball | Orders do not increase with size. New land gives little until integrated. |
| Simple rules, rich interactions | One person is one worker. One region has one owner. One network has one store. |

### What changes from V6.5

| V6.5 problem | V6.6 answer |
|---|---|
| Nobody needs to trade | Unequal deposits, growth demand, contracts without a card (§3, §5) |
| Doing nothing scored about 24 points | Standing counts growth since the opening (§15) |
| War has no goal | War aims and an enforceable settlement (§12) |
| Rivals start 5–17 territories apart | Compact map with a contested region between neighbours (§16) |
| Six cards in the random Dispatch pool | 65 cards and 12 policies (§9, §10) |
| Every affordable card gets played | Three orders a round (§8) |
| Goods are available everywhere | One store, reached through limited links (§4) |
| Losing the capital wipes out Sovereignty | Losses are counted region by region (§15) |

---

## 2. The map: what exists where

Three levels, each with one job. If a fact is not in this table, it should not be on the map.

| Level | Its job | What it holds |
|---|---|---|
| **Hex** | Movement and fighting | Ground, height, river, road or rail, army position |
| **Territory** | One place you can use | Terrain, one deposit or special place, building slots, condition, occupier |
| **Region** | The unit you govern | Owner, stage, people, room, mood, balance of goods, links to neighbours |

**The main simplification:** people, mood, ownership and supply move up to the region. A player governs about 3–7 regions, not 10–25 separate territories.

### Territory
- **Deposit:** Grain, Ore, Fuel or Luxuries, with a limit of 1–3 levels. Each level worked gives 2 a round.
- **Special place instead of a deposit:** Capital, Market, Harbour, University, Cathedral, Ruin, Circle or Wonder.
- **Slots:** 1 normally, 2 in urban land, 3 in a Capital. Improving a deposit uses no slot.
- **Condition:** working, idle, damaged or occupied. "Idle" always names one cause.

### Region
- One **legal owner**. Rivals can occupy single territories, but title changes only for the whole region.
- One **stage**: Unclaimed, Claimed, Secured or Integrated (§7).
- One **identity**, taken from what it does most: farmland, coalfield, foundry, port, market, fortress or capital.
- Up to one **Prize** mark. Prizes are named strategic places fixed at setup: a strait, a pass, a great coalfield, a holy city.

---

## 3. Economy

### Goods

| Good | Comes from | Its one main job |
|---|---|---|
| **Works** | Free people, Power Houses | Pays for orders and building. Unspent Works are lost. |
| **Gold** | Taxes, trade, Markets | Deals, wages, politics |
| **Grain** | Farms | Feeds people and armies; growth |
| **Ore** | Mines | Building, plants, arms |
| **Fuel** | Coal and oil | Plants, rail, engines |
| **Luxuries** | Plantations, workshops | Keeps large towns content |
| **Machines** | Machine Works | Advanced building, rail, engines |
| **Arms** | Arsenal | Regiments and repairs |

*Ore is today's Materiel under a clearer name.*

### People are the budget
**One person does one job.** The game assigns them automatically, and the player may set a region's priority.
1. Each worked deposit level and each plant level needs 1 person.
2. Each regular regiment takes 1 person until it is disbanded or lost.
3. Everyone else gives 1 Works.

So a new mine, factory or regiment always costs something visible: fewer free hands.

### Plants

| Plant | One batch | Level II |
|---|---|---|
| **Power House** | 1 Fuel → 4 Works | Two batches |
| **Machine Works** | 1 Ore + 1 Fuel → 2 Machines | Two batches |
| **Arsenal** | 1 Ore + 1 Fuel → 2 Arms | Two batches |

Each batch needs 1 person. A plant stands in a slot in a Secured or Integrated region. Level II needs Integrated land.

### Other buildings
**Housing** (+3 room), **Granary**, **Market Hall** (+2 Gold and 1 contract), **Port**, **Depot**, **Fort I–II**, **School**. Each has one effect, shown on its picture.

### Upkeep costs
- 1 Grain for every 4 people, plus 1 for every 2 ready units. Round up once for the nation.
- 1 Fuel for every 3 rail links, and 1 for each engine unit.
- 1 Gold for each region beyond four, and 1 for every 3 ready units.
- 1 Luxury for each town: an Integrated region with 6 or more people.
- Income is 1 Gold for every 4 people, plus buildings and trade.

**Shortages never surprise.** The game pays food first, then armies, rail and plants. The player can reorder the last three. The forecast shows what will stop before orders are sealed.

### Every shortage has several answers

| Short of | Buy | Take or settle | Work around it |
|---|---|---|---|
| Grain | Contract | Farmland in the borderland | Granary, Relief Trains, keep troops in reserve |
| Fuel | Contract | Coalfield | Charcoal Process, Fuel-saving Engines |
| Ore | Contract | Mines | Salvage, buy Machines or Arms directly |
| Luxuries | Contract | Plantations | Fairs, schools, smaller towns |

A start where fewer than two of these are possible is rejected at setup.

---

## 4. Links and supply

Regions are joined by **links**. A link moves a set number of goods each round, counting both directions.

| Link | Moves | Needs |
|---|---:|---|
| Track | 2 | Nothing |
| River barge | 4 | A navigable river |
| Road | 4 | Built |
| Sea lane | 5 | A Port at both ends |
| Rail | 8 | Built; Fuel at Upkeep |

**One store per network.**
1. A region uses its own output first.
2. The rest travels to the nation's **store** at the Capital. A Depot adds a second entrance to it.
3. What a region lacks travels back from the store over the same links.
4. Goods that do not fit stay behind and are lost, except what a local Depot or Granary can hold.

The player sees one national store, plus one number for each region: what it adds or lacks. There is no shipping menu.

**A cut-off region** lives on its own output. Its mood falls, its surplus is lost and its armies are out of supply. This makes passes, bridges, straits and railways real targets.

**When a link is full**, food goes first, then armies, plants, building and trade. The full link is marked on the map with the amount left behind.

**A captured Capital or Depot** gives the attacker a quarter of the store, once.

---

## 5. Trade

**Contracts are free to propose.** They need two nations at peace, a linked route, and permission from anyone whose land it crosses.

- **Contract:** a good, 1–4 units a round, a price, and 2–4 rounds. Each nation has 3 contract slots. Markets and Ports add more.
- **Buy order:** each nation may post one good, an amount and a price. Any reachable nation can accept it when planning.
- **Suggested prices:** Grain 1, Ore 2, Fuel 2, Luxuries 3, Machines 4, Arms 4. A nation short of a good is marked, and its suggested price rises by 1.
- **Transit:** the crossed nation earns 1 Gold for every 2 units.
- **Growth demand:** the contract screen shows what a purchase would allow, such as "2 Fuel runs your idle Arsenal".

**Both sides gain Commerce when bought goods are used,** not when they are stored. Only the net flow of each good between two nations counts, so circular trading earns nothing.

**Trade is also leverage:**
- A partner who supplies at least half of what you use of a good is marked **Depended on**. Both sides see it.
- Cancelling gives one round's notice. Breaking a contract at once costs trust (§10).
- War stops trade between the enemies. Neutrals keep trading unless a route is cut or blockaded.

**In round 1,** the diplomat drafts one sensible contract with a neighbour who needs what you have. Either side can change or refuse it.

---

## 6. People, mood and migration

**Room:** 2 for each territory, 4 in urban land, +3 for Housing.

**Growth:** in a fed region with room, spend 2 spare Grain to add 1 person. At most 2 people a round for the nation. New people go to the region you prioritise, or to the best jobs.

**Mood** belongs to the region and has five steps:

| Mood | Effect |
|---|---|
| Eager | +2 Works; ready to fight for its homeland |
| Content | +1 Works |
| Steady | Normal |
| Sullen | Each building or deposit gives 1 less |
| Mutinous | Nothing works; after two rounds it rebels |

Mood moves at most one step a round, with its causes listed. It rises with luxuries, fairs, safety and kept promises. It falls with hunger, crowding, occupation, long wars and harsh policies. With no active cause it drifts back toward Steady.

**Migration:** after Upkeep, one person may leave each hungry, crowded or Sullen region. They go to the most attractive linked region with room and work. They may cross an open border, so a well-run nation can win people from a rival. An arrow shows every move before it happens.

---

## 7. Claiming and maturing land

| Stage | How to reach it | What it gives |
|---|---|---|
| **Claimed** | Settlement Charter, deal or settlement | Deposits give 1 a level; no plants |
| **Secured** | Linked to your network, 2 people, no enemy inside | Full deposits and slots |
| **Integrated** | Two Upkeeps Secured, at least Steady, one thing built there | Level II plants, regular recruits, full standing |

Stages rise at Upkeep, one at a time. A region drops one stage if it is Mutinous or cut off for two rounds in a row. Fully occupied land produces nothing for its owner, but keeps its stage for the peace talks.

**Disputed regions.** If two nations claim the same free region in one round, both claims stand and nobody gets its output. It is settled by a deal, by one side withdrawing, or by force. This is an early conflict that does not begin with an invasion.

**Latent value is visible.** Selecting any known region shows what it could become: deposit limits, slots, links and any Prize. Rivals see building sites and stages in land they can see.

---

## 8. Orders and the deck

### Three orders a round
- Draw to **five cards**. Carry out up to **three orders**.
- **Playing a card** is one order. You also pay its price.
- **Any card can be a Basic Order instead.** Turn it face down and choose one from the table below. The card goes to the discard pile.
- **Keep one** unplayed card for next round. The rest are discarded.
- Moving armies, trade, treaties, recruiting priorities and supply priorities cost no order.

| Basic Order | Effect |
|---|---|
| Labour gang | +2 Works toward one project |
| Militia | 1 Works: raise 1 Militia in any Secured region |
| Repair | 1 Works: fix one building or link |
| Scout | See one region next to your sight |

A bad hand is weaker, but never empty. Orders do not increase with territory, so a large nation must choose which front to govern.

### Kinds of card

| Kind | What happens after it is played |
|---|---|
| **Order** | Goes to the discard pile and returns |
| **Program** | Starts a project. It leaves the deck when finished and its result stays. |
| **Policy** | Leaves the deck and stays in force |
| **Gambit** | Strong, once only |

At most two Programs can be under construction. Works fund projects at Upkeep in the order you choose.

### Building the deck
The starting deck has **10 cards**, so each card returns about every two rounds. Each round, Dispatch gives **one** of these:
1. **Take one of three cards.** It goes on top of your draw pile, so you have it next round.
2. **Improve** a card you own.
3. **Remove** a card. The deck cannot go below 8.

The three cards are:
- **Direction:** from the field you chose last round: Industry, People, Links, War, State or Discovery.
- **Situation:** caused by something real, and it says what: "Because Taveno is hungry".
- **Wildcard:** anything you could use within two rounds.

Surveys, petitions, Wonders and crises can replace the Situation card with a better lead. No card offered may lack a legal use now or a clear path to one.

---

## 9. Card pool

65 cards. Prices: W Works, G Gold, Gr Grain, O Ore, F Fuel, L Luxuries, M Machines, A Arms. C, U and R are common, uncommon and rare. ★ marks the shared starting cards.

### Industry (11)

| Card | Kind | Price | Effect | Improved |
|---|---|---|---|---|
| Improve Works ★★ | Order C | 2W | +1 level to a deposit, up to its limit. Level III also costs 1M. | Costs 1W |
| Raise a Plant ★ | Program C | 6W 1O | Build a Power House, Machine Works or Arsenal | 5W |
| Public Works | Order C | – | +4 Works to one project | +6 Works |
| Second Shift | Order C | 1Gr | One plant runs an extra batch. Its region loses 1 mood. | No mood loss if Content |
| Refit Plant | Order U | 3W 1M | Raise a plant to level II, or change its type | 2W 1M |
| Deep Seam | Program U | 4W 1M | A deposit's limit and level rise by 1 | 3W 1M |
| Charcoal Process | Program U | 3W | Each forest territory gives a plant in its region 1 Fuel | Also neighbouring regions |
| Salvage | Order U | 1W | Gain 2 Ore; 4 from a battlefield or ruin | 3 and 5 Ore |
| Fuel-saving Engines | Program R | 5W 2M | Plants in one region use 1 less Fuel each, to a least of 1 for the region | 4W 2M |
| Combine | Program R | 6W 2M 3G | Two plants of one type in a region each make +1 | 5W 2M 2G |
| Great Exhibition | Gambit R | 2G 1L | +2 Gold for each type of plant running; next Dispatch shows only Industry | – |

### People and land (10)

| Card | Kind | Price | Effect | Improved |
|---|---|---|---|---|
| Housing ★ | Order C | 2W 1O | +3 room | 2W |
| Settlement Charter ★ | Order C | 2W 1Gr | Move 1 person to claim a free region beside yours | Send 2 people |
| Granary | Order C | 2W | Holds 4 Grain locally; the first two hungry rounds cause no mood loss | Holds 6 |
| Harvest Fair | Order C | 2Gr | +1 mood in two regions | Three regions |
| Resettlement | Order C | 1G | Move up to 2 people between linked regions | Up to 3 |
| Open Invitation | Order U | 2G | Up to 2 people come from linked foreign regions that are hungry or Sullen | Up to 3 |
| Garden Towns | Program U | 4W 1L | +4 room; mood rises to Content | 3W 1L |
| Public Schools | Program U | 4W 2G | +1 Works for every 2 free people in a region | 3W 2G |
| Land Reform | Program R | 4G | Your Secured regions integrate one Upkeep sooner | 3G |
| Relief Trains | Gambit U | 3G | When you are hungry: +5 Grain | – |

### Links and trade (12)

| Card | Kind | Price | Effect | Improved |
|---|---|---|---|---|
| Road Gang ★ | Order C | 2W | Make a Track a Road | Two links |
| River Barges | Order C | 2W | Open a barge link along a river | 1W |
| Trade Mission ★ | Order C | 1G | One contract may carry 2 more units a round for as long as it lasts | 3 more units |
| Port Works | Program C | 4W 1O | Build a Port | 3W 1O |
| Railway | Order U | 4W 1O 1M | Make a Road into Rail | 3W 1O 1M |
| Depot | Order U | 3W | A second entrance to the store; supplies armies | 2W |
| Freight Company | Program U | 3G 2W | +1 Gold for every 2 foreign units on your links; one link moves 2 more | 2G 2W |
| Exclusive Contract | Order U | 3G | With consent, a partner sells one good only to you for 3 rounds | 2G |
| Smugglers | Gambit U | 2G | Move 3 units past a closed border or blockade | – |
| Commodity Exchange | Program R | 3W 3G | Once a round, trade 2 of any good for 1 of another | 2W 3G |
| Corner the Market | Gambit R | 4G | Name a good. New contracts for it pay you 1 more Gold a unit for two rounds. | – |
| Transcontinental Line | Program R | 8W 3M | Rail along up to three connected links | 7W 2M |

### War (14)

| Card | Kind | Price | Effect | Improved |
|---|---|---|---|---|
| Raise Regiment ★ | Order C | 2W 1A | Infantry or Cavalry; uses 1 person | Ready at once |
| Gun Batteries | Order C | 2W 2A | Raise 1 Guns | 2W 1A |
| Field Works | Order C | 2W | +1 Fort level, up to II | 1W |
| Forced March | Order C | 1Gr | One army moves 2 farther | 3 farther |
| Field Hospital | Order C | 1G | Mend 1 hit on every unit in one army | Two armies |
| Engineers | Order C | 2W 1A | Raise 1 Engineers | Also builds one Road |
| Guards | Order U | 2W 1A | Turn 1 Infantry into Guards | Two units, 2A |
| Siege Train | Order U | 1A | One army ignores 2 Fort levels this round | Also +1 gun hit |
| Raiders | Order U | 1Gr | Cavalry cuts one enemy link within reach, then returns | Two links |
| General Mobilisation | Gambit U | – | All reserves are ready now; −1 mood everywhere | – |
| Partisans | Gambit U | 1A | When occupied: 2 Militia rise there; the occupier can take nothing this round | – |
| Engine Corps | Program R | 4W 2M 1A | Raise 1 Engine; unlocks buying more at the same price | 3W 2M 1A |
| General Staff | Program R | 4W 3G | Choose generals from five; defending armies in supply gain +1 | 3W 2G |
| War Bonds | Gambit C | – | +6 Gold now; pay 2 Gold in each of the next four rounds | – |

### Statecraft (9)

| Card | Kind | Price | Effect | Improved |
|---|---|---|---|---|
| Envoy | Order C | 1G | +1 Influence with an independent people | +1 with two |
| Agents | Order C | 1G | See inside one rival region for 3 rounds, including projects | Two regions |
| Amnesty | Order C | 2G | A Sullen or Mutinous region becomes Steady | 1G |
| Press a Claim | Order C | 2G | You have a just cause against the owner of one bordering region | Cause lasts all game |
| Guarantee | Order U | 1G | Name a nation or people. You may join its defence without losing trust. | Protects two |
| Sabotage | Order U | 2G | With Agents there: a plant or link stops for one Upkeep | Also costs 1 to repair |
| Pamphlets | Order U | 2G | −1 mood in a Sullen, hungry or occupied rival region you border | −1 in two |
| Cabinet Reshuffle | Order U | 1G | Discard any cards and draw as many. Uses no order, once a round. | Free |
| Great Congress | Program R | 4G | Offer peace on current lines to every war. If any accept, gain 1 trust with all. | 3G |

### Discovery and the Veil (9)

| Card | Kind | Price | Effect | Improved |
|---|---|---|---|---|
| Survey Expedition | Order C | 1W 1Gr | Reveal a region and get a lead matching what is found | Two regions |
| Far Expedition | Order U | 2G 1Gr | Explore a Ruin within three regions; choose one of two finds | Within five |
| Prospectors | Order U | 2W | Add a level 1 deposit suited to the terrain | Level limit 2 |
| Old Almanac | Gambit R | 1 Veil | Reveal a hidden Wonder | – |
| Restore a Wonder | Program R | 6W 2M 1L | Restore a Wonder you hold | 5W 1M 1L |
| Rite of Passage | Gambit U | 1 Veil | One army moves over any ground as if by rail | – |
| Rite of Plenty | Gambit U | 1 Veil | One deposit gives 4 extra this Upkeep | – |
| Rite of Silence | Gambit R | 2 Veil | Nobody can see into one of your regions for two rounds | – |
| Seal the Circle | Program R | 3W 2G | Close a Circle you hold: restore 2 Veil, but it gives no more rites | 2W 2G |

### Rules for the pool
- **Crisis cards**, such as Relief Trains and Partisans, appear only when their crisis is real. They offer a way back, not free points.
- Rare means unusual or build-defining, not simply bigger.
- Each family has a cheap card, a specialist card and something that lasts.
- Use the existing card, action and building pictures until the rules settle.

---

## 10. Estates, policies and reputation

### Three voices
Each nation has **three estates**, not five. Each has a stance: **Backing**, **Watching** or **Opposed**. There are no loyalty points.

- Stances change through real events: a kept or broken petition, or something that estate clearly likes or hates.
- Orders show their reaction before you confirm: a small portrait with a nod or a frown.
- **One petition at a time**, from one estate, open for two rounds. It names a task and a reward: a card, an improvement or a removal. Refusing is allowed. Ignoring two in a row makes that estate Opposed.

| Estate | Wants | Backing | Opposed | Favours cards from |
|---|---|---|---|---|
| Industrialists | Running plants, steady Fuel | First plant each round costs 1W less | One plant sits idle every other round | Industry |
| Workers | Food, room, safety | +1 Works in towns | Second Shift and Mobilisation cost 1 more mood | People |
| Merchants | Kept contracts, open routes | +1 contract | Contracts earn you 1 less Gold | Links |
| Army | Readiness, honour, victories | New regiments are Ready | Wages +1 Gold | War |
| Nobility | Land and rank | Settling costs 1W less | Newly gained land starts Sullen | People, War |
| Crown | Order and kept treaties | One free Amnesty | Policies cost 1G more | State |
| Clergy | Mercy, holy places, a guarded Veil | Mood recovers 1 faster | Rites lower mood at home | Discovery |
| Academy | Schools, surveys, Wonders | Dispatch shows 4 cards | Improving a card costs 1G | Discovery, Industry |

Admiralty, Chancery and the national estates are added after the first test.

### Policies
Four seats: **Labour, Trade, Army, Realm**. Each holds one policy. Policies are offered in Dispatch, and replacing one costs 1 extra Gold.

| Seat | Choices |
|---|---|
| Labour | **Factory Act:** +1 mood in regions with plants; Second Shift is banned. **Long Hours:** each plant region gives +1 Works, but its mood cannot exceed Steady. **Open Settlement:** migrants choose your land first; you must keep borders open. |
| Trade | **Free Trade:** +1 contract and +1 transit Gold for you; you may not refuse peaceful transit. **Tariffs:** +1 Gold on every import; one contract fewer. **Domestic First:** your own needs always beat contracts; partners see this. |
| Army | **Conscription:** regiments cost 1W less; −1 mood when one is lost. **Professional Army:** ready units cost more Gold but have +1 power when unhurt; at most 6. **Provisioning:** armies eat half Grain. |
| Realm | **Central Control:** a fourth order each round, but one fewer card kept and mood rises only to Content. **Local Charters:** regions integrate one Upkeep sooner; taxes fall by 1 Gold for every two regions. **Emergency Powers:** ignore one Opposed estate; every estate drops a stance when it ends. |

### Reputation
Each pair of nations has one public word: **Trusted, Neutral or Wary**. Breaking a treaty or attacking without cause makes every witness Wary. Two rounds of kept terms improve it by one. Wary partners need payment in advance and cannot sign guarantees.

---

## 11. Diplomacy and independent peoples

**A deal has up to two terms on each side:** goods or Gold, a contract, transit, a non-aggression pact, a guarantee, a region, withdrawal of a claim, peace, or a shared view of the map. Both players must agree before orders are sealed.

**The diplomat always shows three things:** what each side gives, what it changes for you next Upkeep, and what breaks it.

**Independent peoples** hold land between nations. Each has a character, one want, one offer and a small budget to buy goods.
- **Influence 0–3** with each nation. Gain it by filling their want, with an Envoy, or by protecting them.
- **At 3, and more than anyone else:** they become your **Protectorate**. They allow transit, buy from you first and count as one Claimed region.
- **After two rounds** as a Content Protectorate, they may join as a Secured region.
- **Attacking one** makes everyone with Influence there Wary, and gives them a cause against you.

This makes a populated border a contest between envoys, traders and soldiers.

---

## 12. War

### Aims give war a point
There is no declaration delay. Your first hostile order asks for **one aim**, shown to everyone when orders resolve.

| Aim | Hold this to enforce it | What you get |
|---|---|---|
| **Annex** | Every territory of one named region | Its title, starting Claimed and Sullen |
| **Open the way** | A named link, port or pass | Transit and 2 units of its capacity for the rest of the game |
| **Reparations** | Any 2 territories | 3 Gold or 2 goods a round for three rounds |
| **Break their arms** | A Fort, Arsenal or beaten army | They disband 2 units and cannot attack you for three rounds |
| **Liberate** | A region lost by you or an ally | It returns at its old stage |

A **just cause** exists when they attacked first, broke a deal, hold your former land, dispute a claim, or you Pressed a Claim. Without one, witnesses become Wary and your regions lose 1 mood.

### Ending a war
- **By agreement** at any time, on any terms.
- **By settlement:** if you hold everything your aim names at **two Upkeeps in a row**, and your war score is at least 3 higher, you may enforce the aim. The defender can stop this by retaking any part.
- **By exhaustion:** after three rounds of war, both nations lose 1 mood a round until peace.

War score comes from holding land, winning battles, blockades and cut-off armies. It is spent when the settlement is made.

**A fast war should pay inside eight rounds:** attack in round 3, hold in 4 and 5, take title in 5, secure it in 6, integrate it by 8. A stalled war should cost both sides more than a trade deal would have.

### Occupation
Occupied land gives its owner nothing. The occupier chooses:
- **Requisition:** take half its goods. The region will join you one mood step lower.
- **Administer:** take nothing. Its mood holds steady and integration is one Upkeep shorter.

### Armies
Up to 8 units under a general, covering 1–5 hexes. Units are **Ready** or in **Reserve**. Reserves eat nothing and cost no wages, but need one Upkeep to become Ready. Anyone who can see the army sees it mobilising.

| Unit | Power | Role |
|---|---:|---|
| Militia | 1 | Home defence only; uses no person |
| Infantry | 2 | Holds ground |
| Guards | 3 | Assault |
| Cavalry | 2 | Fast; pursues and raids |
| Guns | 1 | Hit before the clash |
| Engineers | 1 | Ignore 1 Fort level; cross rivers freely |
| Engine | 4 | Breaks through; needs Fuel and Road or open ground |

A unit takes 2 hits. One hit halves its power. It mends 1 hit at Upkeep in supply for 1 Arms.

**Orders:** March, Hold, Dig in, Support a neighbour, or Withdraw if attacked. These are chosen before sealing. The existing simultaneous movement stays.

### Battle: three lanes, three beats
The game places units in left, centre and right lanes. The player can pick a simple plan: **even line, strong centre, strong flank or screen**. Open ground allows 2 front units in each lane. Rough ground uses two lanes. A pass or bridge uses one.

1. **Guns.** Each supporting Guns unit makes 1 hit. Each Fort or dug-in level stops 1.
2. **Clash.** Compare power in each lane. The weaker side takes 2 hits, the stronger 1; a tie is 1 each. An unopposed lane adds +1 to the lane beside it.
3. **Pursuit.** The side that won more lanes holds the field. Its unopposed Cavalry and Engines make 1 more hit each as the enemy retreats.

There is no dice roll. Uncertainty comes from what you have not scouted, where armies go, and which plan the enemy chose. The preview shows a range when enemy units are unknown.

**First table test:** use the existing V4 battle and odds. Build the three-beat battle after that test shows that players have reasons to fight.

### Generals
Choose one of three when an army is formed: **Cavalier** (pursuit +1 hit), **Stalwart** (+1 when holding), **Sapper** (ignores 1 Fort level), **Quartermaster** (army eats half), **Pathfinder** (rough ground costs 1), **Gunner** (one extra gun hit). The general's flag shows the specialty.

### Different ways to fight
Mass infantry covers land. Guns and engineers beat forts slowly. Cavalry cuts links. Engines break through but depend on Fuel. Forts buy time but can be bypassed. Fleets stop trade and land troops. None should be needed by every nation.

---

## 13. The sea

Sea zones already exist. Each fleet chooses one mission: **Escort**, **Blockade**, **Patrol** or **Land an army**.
- **Gunboat:** 1 power, cheap. **Cruiser:** 3 power, needs Fuel. Transports are part of the Land mission.
- The strongest fleet controls a zone. If two hostile fleets meet, they fight the same clash in one lane.
- **Controlled:** your sea lanes work. **Contested:** all lanes there move half. **Blockaded:** enemy Ports there move nothing.
- A landing needs control or a free zone. It arrives Worn unless it lands at a friendly Port.

There is no naval score. Sea power matters through trade, supply and landings.

---

## 14. Knowledge, Wonders and the Veil

| Level | What you know |
|---|---|
| Unknown | Blank paper |
| Remembered | Ground, deposit and owner, with "seen in round 3" |
| Seen | Armies, stage, buildings and building sites |
| Inside | Goods, mood causes, projects and stores, through Agents or a shared map |

Standing and wars are public. Goods, hands and exact projects are private.

**Surveying** links map and deck: a coal survey may offer Deep Seam, a river may offer Barges, a ruin may offer a rite, and an old frontier may offer Press a Claim. The offer names the place that caused it.

**The Veil** is one shared reserve of **12** in a four-player game. It never refills by itself.

| Reserve | The world changes |
|---:|---|
| 8 | Circles are visible to everyone |
| 4 | Each rite lowers mood in one neighbouring region |
| 0 | Rites end for good. Wonders remain. |

Wonders are rare Prizes. Holding one gives a small effect; restoring one gives its full effect and counts toward Legacy.

---

## 15. Standing, Legacy and the ending

### Four live measures
**You score for what you have built since the opening, not for what you were given.**

> Points = 20 × (now − opening) ÷ (goal − opening), never below 0. Beyond the goal, a measure can reach 25 at one and a half times that growth.

| Measure | What counts | Opening | Goal |
|---|---|---:|---:|
| **Industry** | Plant levels that ran this Upkeep | 0 | 6 |
| **Prosperity** | People fed and at least Steady | 12 | 20 |
| **Commerce** | Net traded goods that were used, plus half of foreign goods crossing your links | 0 | 8 |
| **Dominion** | Regions: Claimed 1, Secured 2, Integrated 3; a Prize adds 2 | 9 | 18 |

- Every nation has the same openings and goals.
- Standing uses the **average of the last two Upkeeps**, which weakens last-round grabs.
- A cut-off region counts one stage lower. An occupied region counts for nobody.
- The room above 20 lets a specialist keep growing. Four balanced measures are not required.

### Legacy: turning points
Each is worth **5**, once, and stays after losses. At most four count. The first five are open to everyone. Each nation also draws two private ones from the rest.

| Turning point | Condition |
|---|---|
| **The Settlement** | Win an aim, or broker a peace, and see its terms kept for two Upkeeps |
| **From the Ashes** | Bring a region from occupied or Mutinous back to Integrated |
| **The Great Line** | Join three Integrated regions by rail and move 6 goods on it in one round |
| **The Indispensable Nation** | Two nations depend on you for two rounds |
| **A New Province** | Bring one gained region to Integrated |
| The Lamp Relit | Restore a Wonder |
| The Social Compact | Meet petitions from two estates that both have a rival view |
| The Long Truce | Keep a pact for three rounds with someone you fought |
| The Last Keeper | Hold a sealed Circle when the Veil is 4 or lower |
| The Open Door | Gain 3 people from abroad |

### Ending
- **Test game:** 8 rounds. After round 6 the final session begins and everyone knows two rounds remain.
- **Full game, later:** from round 7, a nation at 65 starts a two-round finish. The latest end is round 12.
- Highest standing wins. Equal scores share victory.
- The standing sheet shows a **now** and a **rising** value. Rising counts only things that viewer can see, such as a plant due next round.

---

## 16. Four test nations and the opening

Profiles use existing nations whose mottos fit. A lore check is still needed.

| Nation | Strong | Fair | Weak | None | Two natural plans | Extra cards |
|---|---|---|---|---|---|---|
| **Kahedriya**, seed and faith | Grain 3 | Ore 2 | Luxuries 1 | Fuel | Grow and attract people; settle and integrate | Harvest Fair, Survey Expedition |
| **Aurebor**, coal and princes | Fuel 3 | Grain 2 | Ore 1 | Luxuries | Export fuel; power and heavy industry | Public Works, River Barges |
| **Qolla**, gauge and gun | Ore 3 | Fuel 2 | Grain 1 | Luxuries | Machines and rail; arms and conquest | Gun Batteries, Second Shift |
| **Haus Rang de Fre**, credit and cargo | Luxuries 3 | Grain 2 | Fuel 1 | Ore | Brokerage and transit; influence and ports | Envoy, Port Works |

Numbers are worked deposit levels. Each gives 2 goods a round.

**Everyone starts with:** 3 Integrated regions, 12 people (6 at deposits, 6 giving Works), Roads between home regions, 2 Infantry in reserve, 6 Gold, 4 Grain, and 2 each of Ore, Fuel, Luxuries, Machines and Arms. Works income is 6. Army people are counted outside the 12.

**First pressure:** with 2 ready units, food costs 4 a round. Kahedriya makes 6, two nations make 4, and Qolla makes 2. Kahedriya's spare 2 is exactly what Qolla lacks. Qolla's stores last two rounds without help.

**Starting deck (10):** the eight ★ cards and the nation's two extra cards.

### The opening map
The generator stays. A new setup pass prepares its output:
1. **Compact size.** At half scale, three test maps gave 70–74 regions. Most seats had a rival 3 territories away, against 5 or more on the standard map. Two seats were still 7 away, so size alone is not enough.
2. **Seats in contact.** Choose home regions so each nation has two neighbours with exactly one region between them.
3. **The borderland.** Each such region gets a Prize or a deposit that at least one neighbour lacks. No nation starts with it.
4. **Independent peoples** hold some other gaps; at least two free regions touch every nation.
5. **Check and reroll.** Reject a map if a seat has fewer than two answers to its shortage, no free region, or no route to a trading partner.

---

## 17. The round

| Step | What happens | Target time |
|---|---|---|
| **1. News** | The round's results on the map, then one short report | 45 s |
| **2. Dispatch** | One of three cards, an improvement or a removal; choose the next direction | 30 s |
| **3. Plan** | Three orders, armies, deals, priorities; everyone at once | 4–5 min |
| **4. Resolve** | Deals → orders → movement → battles → claims and settlements | 60–90 s |
| **5. Upkeep** | Output → food → supply and trade → plants → projects → growth and mood → stages → standing | 30 s |

**Order of resolution inside each step** is by stated priority, then by a hidden shuffled seat order that changes every round. Creation order and territory names never decide who gets scarce capacity.

Eight rounds at these times take about 60–70 minutes, plus teaching. That needs to be measured.

---

## 18. Interface and map

### What the current screen shows
A round 1 view at 1600 × 900 showed these problems:
- The home realm fills a small part of the screen, inside a large blank area.
- Every territory has a tag of equal weight. Nothing says which one matters.
- Tags float over unexplored land and, zoomed out, cover the crest and names.
- Five estates take the centre of the top bar. No route, shortage, border threat or goal is visible.
- A card's rules are below the screen edge.

### Principles
1. **The map answers "where". The panel answers "why". The tip answers "what is this".**
2. **Paint first, icon second, number third, sentence last.**
3. **One plaque for each region, and one alert on each plaque.** The worst problem wins.
4. **Quiet when fine.** A working mine needs no label. An idle one does.
5. **Never show a cost without its result,** or a problem without a way to act on it.
6. **Every number opens its reasons.**
7. **Colour is never the only sign.** Use pattern, shape or icon as well.

### Three zoom levels

| Level | The question it answers | Shows | Hides |
|---|---|---|---|
| **World** (far) | Who holds what, and where is the pressure? | Nation washes, crests, wars, Prizes, main routes, army flags | Regions' goods, buildings, territory lines |
| **Realm** (default) | What does each region do and need? | One plaque per region, links, borders, stage, armies | Territory numbers |
| **Ground** (near) | What stands here and where can I act? | Deposits, buildings, slots, hexes, units, damage | Region plaque shrinks to its name |

The camera starts at **Realm**, framed on the home regions, the borderlands and the nearest rival edge. Region and territory tags never show together.

### The region plaque

```
   ◔  TAVENO            ◔ stage ring (1, 2 or 3 parts)
  [coal] +4  ⚠ no road   identity · what it adds · one alert
```

- **Own region:** name, stage, identity, net main good, one alert.
- **Rival region in sight:** name, stage, identity, Prize or building site. No goods without Agents.
- **Remembered:** faded name and identity, and the round it was seen.
- **Unexplored:** nothing.

Alert priority: enemy inside → starving → Mutinous → cut off → plant idle → link full → crowded → free slot. A free slot appears only while planning.

### How the land itself tells you

| State | Drawn as |
|---|---|
| Unclaimed | Pen drawing without paint |
| Claimed | Light wash with open hatching |
| Secured | Full wash |
| Integrated | Full colour with richer detail |
| Disputed | Woven stripes of both colours |
| Occupied | Owner's wash under the occupier's diagonal stripes |
| Working deposit or plant | Fields, headframe or chimney with smoke; more buildings at higher levels |
| Idle | Cold and grey, no smoke, small cause icon |
| Building site | Scaffold with a progress ring |
| People | More houses as the region grows |
| Mood | Normal: nothing. Sullen: grey flags. Mutinous: red flags and fires. |
| Link | Dotted track, brown road, black rail, blue barge or sea line |
| Full or cut link | Thick red-brown section, or a visible break |
| Prize | One large landmark and a gold seal |

### Lenses
Only one lens is active. Each recolours the map and changes the number on the plaque. They replace the separate map toggles.

| Lens | Map colour | Plaque number | Also shows |
|---|---|---|---|
| **Realm** (default) | Owner and stage | Net main good | Alerts |
| **Supply** | Fully supplied to cut off | Goods in or out | Link load, such as 6/8, and the store entrances |
| **Trade** | Partners and dependence | Your trade through it | Contracts, buy orders, blocked routes |
| **People** | Mood | People / room | Migration arrows |
| **War** | Control and threat | Fort level | Army reach, supply range, aims and what must be held |
| **Future** | Current stage and potential | Upkeeps to next stage | Free slots, deposit limits, visible rival projects |

Dragging a card or selecting an army switches to the useful lens, then back again.

### What appears where

| Information | World | Realm | Ground | Hover | Side panel |
|---|:-:|:-:|:-:|:-:|:-:|
| Owner, border, war | ● | ● | ● | ● | ● |
| Stage | | ● | paint | progress | what is missing |
| Region identity and net good | | ● | | all goods | full balance |
| Deposit and level | | | art | ● | ● and limit |
| Building | | biggest only | art | effect, state | inputs, output, staff |
| Free slot | | alert | outline | what fits | ● |
| Idle, hungry, cut off | | ● | ● | cause | cause and fixes |
| People and room | | lens | houses | ● | jobs and arrivals |
| Mood | | if bad | flags | word | every cause |
| Links | main | ● | ● | load, limit | goods carried |
| Contracts | | lens | | partner, amount | link to deal |
| Army | flag | flag, size | units | power, order | full card |
| Prize or Wonder | ● | ● | ● | effect | story, conditions |
| Rival project | | if seen | scaffold | what, when | known details |
| Estate reaction | | | | on orders | reason |
| Terrain effects | | | art | move, defence | ● |

### Hover
**A tip appears after about 0.3 seconds. It has at most four lines.**

- **Territory:** name and ground · what it gives now · state and cause · what you can do.
  *"North Pit, hills · 4 Ore · Working · Can reach level III."*
- **Link:** type · 6 of 8 used · what it carries · what was left behind.
- **Army:** general · size and power · Ready or Reserve · supplied or not.
- **A good in the top bar:** its makers and users light up on the map.
- **A standing measure:** the regions that add to it light up, with their points.
- **An estate:** what its current wish needs lights up.
- **A card in hand:** legal places light up before it is dragged.
- **A dragged card over a place:** the full price and a before → after line: *"2 → 4 Fuel each round. Uses 1 worker. Link will be full."*

Holding **Alt** pins the tip so its words can be explored.

### Side panel: one region, no tabs
Opens on the right when a region is selected, about 380 pixels wide. The map moves so the region stays visible.

```
┌──────────────────────────────────────┐
│ TAVENO  coalfield        Secured ◑   │  identity and stage
│ Integrates in 1 round if Steady      │  what comes next
├──────────────────────────────────────┤
│ ⚠ Road full: 2 Fuel left behind      │  worst problem
│   [Build rail]  [Set priority]       │  fixes available now
├──────────────────────────────────────┤
│ People 5/6 ☻☻☻☻☻○   Steady ▬         │  jobs shown on figures
│ Makes  Fuel 6   Works 1              │
│ Needs  Grain 2  → sends out 4        │
├──────────────────────────────────────┤
│ [map of its territories]             │
│ 1 North Pit    Fuel II of III   ●    │  one row per territory
│ 2 Old Town     Power House  idle ⚠   │  click opens it in place
│ 3 Riverside    free slot        +    │
├──────────────────────────────────────┤
│ Links  → Zlatna road 4/4 · → Kerin.. │
│ Cards in hand that fit: [▣] [▣]      │
└──────────────────────────────────────┘
```

- Clicking a territory row or its place on the map expands that row. It shows inputs, output, staff, limits and actions.
- An enemy or independent region uses the same layout, with unknown rows left blank and marked with the last round seen.
- "What it could become" folds out at the bottom.
- Selecting an army, fleet, link or people replaces the region panel. There is only ever one panel.

### Main screen

| Place | Content |
|---|---|
| Top left | Crest, round, and **four standing bars** with Legacy seals. Rising value in lighter ink. |
| Top centre | Three estate portraits with stance, and the current petition as one line |
| Top right | Store: each good with its change next Upkeep. Red when it will run out, with rounds left. |
| Left edge | Up to four **attention slips**, sorted by urgency. Clicking one goes to the place and opens the fix. |
| Under the slips | The six lenses |
| Bottom centre | Hand, with name, price and one-line effect fully visible at rest |
| Above the hand | **Three order seals.** Each filled seal shows the order and can be clicked to undo. |
| Bottom right | Seal orders, and who is ready |
| Right side | The one context panel |

The Operations desk, resource overlay and five-estate strip disappear. Their useful parts move into the seals, slips, store and lenses.

**Large screens are for work across places:** Trade and deals, Nations, Armies, and Deck and policies. Each opens over the map and closes back to the same view.

### Before sealing
A one-line forecast: *"Next round: +2 Fuel, −1 Grain (3 rounds left), Taveno integrates."* The game warns only about unused orders, new hunger, cut-off armies and expiring deals.

### After resolving
Five short scenes play on the map: **deals, orders, battles, supply, results**. Scenes with nothing important are skipped. Then a report lists at most five lines about you and three about the world. Every line can be clicked to see where and why.

### Is it readable? Four quick checks
Show a new player the screen for ten seconds, then ask:
1. What are you short of?
2. Which region needs attention, and why?
3. Which rival is the greatest threat?
4. What will the selected card change?

At least three of four people should answer three of these correctly before more visual detail is added.

---

## 19. Risks and what to watch

| Risk | Sign in play | First thing to try |
|---|---|---|
| Three orders feel too tight | Good cards are kept for several rounds | Four orders in rounds 1–2 |
| Shortages feel unfair | One nation always asks first | Raise starting stores before changing deposits |
| Everyone trades and nobody fights | No aim is chosen by round 5 | Better Prizes, fewer routes around them |
| Early war decides everything | A nation has no useful orders by round 5 | Stronger forts and reserves at home |
| Enforced settlements feel like theft | Losers did not see it coming | Louder countdown on the held region |
| Dependence kills the buyer | A single broken contract stops half an economy | Longer notice |
| Link limits feel like bookkeeping | Players open Supply every round | Raise Track to 3 and Road to 6 |
| Legacy becomes a checklist | All nations earn the same four | More private turning points |
| People jobs are confusing | "Why did my Works fall?" | Show jobs on the figures and before each order |
| Too much at once | Planning passes 6 minutes | Turn off sea, Veil and policies for game one |

### Smallest version worth playing
Sections 2–9, 11, 12 with the V4 battle, 15, and the Realm and Ground views. Sea missions, migration, Veil thresholds, private Legacies and the three-beat battle can be switched off separately. Each is a flag, so tables can compare games with and without it.

---

## 20. Decisions for you

I chose an answer to each so work can start. These are the ones most worth challenging.

1. **People, mood and title belong to regions.** This is the biggest change from V4 and the main reason the map can become readable.
2. **Three orders a round.** It creates choices, but limits how much a rich nation can do.
3. **Trade needs no card.** Cards make trade better. They do not permit it.
4. **A winner can enforce an aim after holding it for two Upkeeps.** Without this, a loser can refuse forever.
5. **Battles have no dice.** Hidden information provides the uncertainty.
6. **Three estates instead of five**, with stances in place of loyalty points.
7. **Standing starts at zero** and counts growth.

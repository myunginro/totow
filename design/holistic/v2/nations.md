# Nations v2: asymmetry under simultaneous turns

Owner: Nations designer. Confidence marks: **[H]** high, **[M]** medium, **[L]** needs a sim.
Baseline: MERGED_v1 §Nations plus review_nations.md. Everything not mentioned here stays as in MERGED_v1.

## 1. What simultaneity breaks or changes

I sorted all 32 powers, 16 signatures and 16 variants by how they meet a blind, all-at-once round.

| Effect | Nation pieces affected | Verdict |
|---|---|---|
| **Reactive help arrives a round late.** Ally calls are now next-round dispatches. | Albis (2 alliances) | Weaker. Fixed through pre-committed Support (below) |
| **Posture-specific bonuses make a nation predictable.** A bonus to Hold tells every attacker to Flank, which empties the 2×3 guess. | Ambara Fastness (Hold in rough), Kaisen Samurai "charge" (Assault) | Rewritten as posture-neutral |
| **Contest values matter far more.** Claims and Influence are now summed bids. | Columbra, Zaporova, Qolla, Pashar, Hanlin | Stronger. Needs an explicit Claim definition (§3) |
| **Hedging is extra valuable when you can't see rivals.** Doing two things at once means you don't have to guess. | Morwen Sea Lords (Patrol + Blockade), Tavaru (2 voyages) | Stronger. Trimmed |
| **Information is the scarce good.** | Vantaro agents, Scout units (Vellaine, Tarkhan) | Stronger. Watched, not buffed |
| **"First to arrive" races** become scheduled arrivals. | Tavaru Landfall | Changed. Speed is now the clean power |
| **Effects that happen mid-round.** A "draw" played in Plan resolves at Home, after you locked in. | Hanlin, Columbra, Tavaru signatures | Become **Prepare** (next hand) |
| **"At war / at peace" conditions** could flip during resolve. | Albis, Kaisen, Kesselmark signatures | All conditions read the **round-start snapshot** |
| **Hidden instant defence.** Hired units arrive at Home, before Battles. | Albis Free Companies, Vantaro Condottieri | Stronger, but it's a real guess (Gold spent on an attack that may not come) |
| **Movement in ticks** turns speed into "where the armies meet". | Tarkhan, Zanjar Monsoon, Dhows, Star Canoes | Slightly stronger. No change |
| **Tie rule (lower projected VP wins)** | none | **Rule: no nation power ever wins or breaks ties.** The tie stays a pure catch-up rule |

No nation power depended on seat order or initiative. Novgara's Veche and the Diet already work as secret picks.

## 2. Proposal

### 2.1 Design rules for every nation [H]
1. **Posture-neutral.** No power or variant changes a specific posture's or approach's results. Bonuses are morale, Walls or cost. A *restriction* on postures is allowed, because it gives rivals readable information (Samurai).
2. **Snapshot conditions.** "At war", "at peace" and "adjacent to" read the round-start snapshot.
3. **No mid-resolve choices.** Any choice a power needs (loot Gold or a good, Survey reward) is pre-set in Plan or comes as a next-round dispatch.
4. **Powers fire visibly at Reveal.** Each power has an icon that pops on the map when it applies ("Bushido +1", "Porte: free"). This makes the all-at-once flip readable.
5. **Signature upgrade line:** "both options +1 to their main number."

### 2.2 The 16 nations (changes in bold)

| Nation, one line | Plans | Power A | Power B | Signature (choose one) | Variant (replaces) | Pillar |
|---|---|---|---|---|---|---|
| **Albis**: rich in peace, dangerous to touch | trade, build | Armed Neutrality: +1 Gold each round you start at peace; may hold 2 alliances; **your Support posture also covers adjacent allied regions** | Free Companies: hires mercenaries at 1.5×, outside the army cap; **hired in Plan, they fight this round** | +4 Gold if at peace / a free Line | Pike Companies: Line + Anchor | Merchants |
| **Ambara**: the unconquered highlands | build, war | Fastness: +1 Walls on forts and cities; **armies defending in hills or mountains +1 morale, whatever their posture** | Ascetic Synod: Frontier and capital tier 3 need no Materiel | +3 Gold, Clergy +1 / resolve 1 issue, +1 Renown | Synod Wardens: Line + banish | Clergy |
| **Columbra**: rails carry the frontier | build, explore | Iron Horse: rails −1 Works, +1 reach | Manifest Frontier: a Settle next to your rail costs 1 less **and gets +1 Claim** (draw cut) | +3 Works and a free rail / a Settle at −2 | Rail Guns: Artillery + rail muster | Industrialists |
| **Hanlin**: the deepest hand, a ring of tributaries | build, explore | Mandarinate: +1 card in hand while Academy Support is 5+ | Tributary: Patron at relations 5; each client pays +1 Gold | **Prepare 2** / +2 Sway | Rockets: Artillery paid in Gold, unreliable | Academy |
| **Kaisen**: samurai who modernise overnight | war, build | Bushido: +1 morale when **strictly** weaker at battle start (in a melee, against the side it targets) | Rapid Modernisation: round-4 units from round 1, Landship from round 7, first City −2 Works | a free Guards if at war / +2 Gold, +1 Renown | **Samurai: Guards +1 morale; an army with Samurai can't Withdraw** | Crown |
| **Kesselmark**: the arsenal of the continent | build, war | Foundry Towns: Industrial regions +1 output and +1 Works | Arms Exporter: guns and engines −1 Materiel; your Materiel sells at +1 | +3 Works / a free Artillery if at war | Foundry Guns: Artillery + Breach 2 | Industrialists |
| **Morwen**: rules the waves | trade, war | Admiralty: +1 Gold per sea route; no pirate skim next to its ports | Sea Lords: **a fleet on Blockade also counts as Patrol in that one sea**; route Gold a blockaded enemy loses goes to Morwen | +2 Gold and a free Frigate / +4 Gold | Royal Marines: Marines + Anchor | Admiralty |
| **Novgara**: the bell decides | trade, build | Veche: 3 estates come forward at each Diet | Kontor: +4 warehouse; overflow sells at full price | Calm 2, +2 Gold / your two lowest estates +1 | Ushkuiniki: Light Infantry + Raider, no river penalty | Workers |
| **Pashar**: firmans, caravans, janissaries | trade, war | Porte: **once a round**, a Sway's +2 needs no Gold | Caravanserai: +1 Gold on every route you are part of | Sway +2, +1 Renown / a free Janissaries | Janissaries: Guards from round 1, +0.3 fire; desert if unpaid | Chancery |
| **Qolla**: the silver mountain | build, explore | Silver Veins: +1 Gold per tier-2+ hill or mountain region (max 3) | Royal Road: no terrain surcharge on Settle; +2 reach | +4 Gold / +2 Gold, +2 Works | Silver Guard: Guards from round 1, upkeep in Luxuries | Workers |
| **Tarkhan**: strike, loot, ride on | war, explore | Steppe Raiders: all-cavalry armies Pillage for 0 Energy and loot double (**loot type set in Plan**; max 1 per army per round) | Yam Relay: Surveys −2 Gold and may start from an army | a free Light Cavalry / +1 Renown, +2 Gold | Horse Archers: Light Cavalry + Skirmish | Army |
| **Tavaru**: the far coasts are theirs | explore, trade | **Wayfinding: your voyages arrive 1 round sooner (min 1) and cost 1 less Gold** | Mana: courting a circle needs no demand | a free Survey / **Prepare 2** | Star Canoes: a Sloop that carries 2 units | Admiralty |
| **Vantaro**: bankers and spies | trade, explore | Banca: at Upkeep, 1 Gold interest per 6 held (max 3); Gold cap +10 | Council of Ten: +1 agent; Heat doesn't rise from operations against trade partners | +2 Gold, +1 per route / a free Infiltrate | Condottieri: Guards hired with Gold, never desert | Merchants |
| **Vellaine**: the court everyone envies | build, trade | Grand Cru: Luxury petitions need half the amount | Salon: +1 Renown in a round when any partner imports your Luxuries; +1 Influence in neighbouring foreign regions every 3 rounds | Ship your best good ×2, +1 Renown / calm 2, Nobility +1 | Balloon Corps: Light Infantry + Scout | Nobility |
| **Zanjar**: monsoon traders | trade, explore | Monsoon: odd rounds sea routes +2 Gold; even rounds ships +1 move | Dhow Network: each Port adds a route slot (cap 7) | +1 Gold, +1 per route / a free Frigate | Dhows: Frigate, 3 Works, speed 3, −1 hull | Merchants |
| **Zaporova**: settlers who ride | explore, war | Settlers: a Settle takes 3 territories; **each is contested separately, and you keep the ones you win** | Free Host: may attack neutral land from round 1; land taken there skips "recently taken" strain | Settle with a free Militia / +2 Works, +1 Renown | Cossacks: Light Cavalry + Colonial | Army |

### 2.3 Why the changed items changed
- **Albis [M]:** ally calls now come a round late, so guarantor help moves to pre-committed Support. Mercenaries become its blind gamble: Gold spent on a threat read from the snapshot.
- **Ambara [H]:** a Hold-only bonus made it an always-Hold turtle that is simply Flanked. A flat bonus keeps the guess.
- **Columbra / Zaporova [M]:** Columbra *wins* contested settles near its visible rails; Zaporova *spreads* wider and loses part of a Settle, not all of it.
- **Kaisen Samurai [M]:** "can't Withdraw" is a deliberate tell. Rivals know Assault is safe; Kaisen gets +1 morale for it.
- **Morwen [M]:** one fleet holding both missions everywhere removed its only guess (which sea to cover).
- **Pashar [M]:** Sways cancel one for one, so an uncapped free +2 would win every Influence region.
- **Tavaru [H]:** arrival rounds are public at launch, so rivals see a lost coast and go elsewhere. "2 voyages in flight" is cut (the explore plan grants it).
- **Signatures [H]:** Prepare replaces draw. Own-realm "+N Gold" should credit at queue so it can be spent in the same Plan (Cards/round flow decide; my numbers assume it).

### 2.4 Starting positions [M]
1. **Seat first, nation second.** The map and seats are shown. Each player is dealt 2 nations from the 16 (no repeats; 8 seats use all 16) and 2 plans, and secretly keeps 1 of each. Everything reveals together. Picking a nation that suits the seat is a decision, and no collision is possible.
2. **Home fit after the pick.** One home lordship converts to the nation's tag (as now), and one wild region next to the capital converts to its home terrain: hills (Ambara), mountains (Qolla), steppe (Tarkhan, Zaporova), plains (Columbra). Maritime nations (Morwen, Tavaru, Zanjar) get a Port in the capital. Worldgen already gives every seat coast.
3. **Arcane-leaning nations** (Columbra, Hanlin, Kesselmark, Tavaru) keep a circle marker within 2 regions.
4. **Dawn fairness:** each capital should have 2 wild regions that only it touches and at least 2 that a neighbour also touches. The settle nations need contested land to matter, and nobody should lose their whole start to a blind bid. This one is Growth's to own.

### 2.5 CPU (Brain.plan, no view of rivals' plans) [M]
- **Pick:** score (nation, plan) pairs by the seat's terrain and coast plus `NATION_PLAN_W` (1.0 natural, 0.6 other).
- **Threat from the snapshot:** sum enemy strength within one move. Albis hires mercenaries when the threat is above 1.3× its defence *and* the rival has a casus belli. Kaisen counts Bushido as +1 morale in its odds and does not shrink armies on purpose.
- **Contests:** Columbra adds +1 Claim near rail. Zaporova picks Settle triples that face the fewest rival-adjacent territories. Pashar spends its free Sway where last round's rival Influence was visible.
- **Tavaru:** read the public voyage arrival times and target coasts it reaches first.
- **Vantaro:** hold Gold to the next multiple of 6 unless a spend scores more than 1 Gold of interest.

## 3. Interfaces

| Domain | I need | I give |
|---|---|---|
| Growth | **Claim = Works bid on top of the cost, +1 adjacency.** Discounts must not lower a Claim, or else cost-cutting nations lose contests. Per-territory contests for multi-territory Settles. A rule for two Landfalls on one coast in the same round (I suggest both score). The Patron tie rule stays with the incumbent. | Two Claim nations (Columbra, Zaporova) and one with a terrain discount (Qolla) |
| Military | Support covering allied regions (Albis only). Melee targeting for Bushido. Mercenaries hired in Plan fight this round. The meaning of Scout (I assume "+1 edge vs the scouted army"). | Posture-neutral variants; one restriction-variant (Samurai) |
| Cards and round flow | Prepare in place of draw; own-realm gains credited at queue; snapshot conditions | 16 signature upgrade lines (generic +1 rule) |
| Economy | Single-price market; seller bonuses (Kesselmark +1) paid on top of the price; interest after the market, before the Gold cap | Kontor and Arms Exporter as market actors |
| Arcane and intrigue | Security set in Plan; agent cap; Heat | Vantaro as the information nation; Wardens' banish; Mana |
| Society | Diet picks secret and simultaneous | Veche, Grand Cru, pillar estates |

## 4. Offsets
- **One free answer each.** Albis: make peace, keep away from its allies. Ambara: fight in the open or not at all. Columbra: settle away from its (visible) rails. Hanlin: Sway its clients to 6+. Kaisen: attack at equal or larger strength; Assault its Samurai. Kesselmark: stay at peace. Morwen: land routes, spread blockades. Novgara: contest its Ministers. Pashar: push two regions (its free Sway covers one). Qolla: take its hills. Tarkhan: garrisons and Militia. Tavaru: the other coast. Vantaro: set Security high in Plan, force it to spend. Vellaine: grow your own Luxuries. Zanjar: its Monsoon is a public calendar. Zaporova: contest one territory of each triple.
- **All-ins show on the snapshot:** banked Gold (Albis, Vantaro), massed armies (Tarkhan, Kaisen), launched voyages (Tavaru). Nobody can adjust mid-round, the all-in player included.
- **No safe nation plan:** turtles (Albis, Ambara) earn only modest peace income, and the Concert's Balance casus belli hits them like anyone.

## 5. Cuts and simplifications
- The draw effects on 3 signatures and on Manifest Frontier.
- Zaporova's 3 Homestead tokens.
- Albis's "max 3 per Diet span".
- Kaisen Samurai's "from round 1" (Rapid Modernisation already gives it).
- Tavaru's "2 voyages in flight".
- "Mercenaries never desert" from Council of Ten (it lives on the Condottieri variant only).
- The Janissaries' "Drilled" keyword becomes a plain +0.3 fire.
- **Intro game (6 nations, one power each):** Albis, Ambara, Kesselmark, Morwen, Tarkhan, Tavaru. They cover every plan, and none needs Claim or Influence math.

## 6. Test targets (16 × ≥200 games per seat count)

| Stat | Target |
|---|---|
| Nation win rate | 0.8–1.2× fair share at 4, 6 and 8 seats |
| Natural plan picked | 70–85% |
| War plan share | ≤30% |
| Each power fires in a nation-game | ≥70% |
| Contests won via the tie rule, per nation | ≤15% of its contests |
| `orders_failed` rate per nation | ≤12% (Columbra and Zaporova ≤15%) |
| Albis mercenaries that fight in the round hired | 30–60% |
| Bushido applies, share of Kaisen battles | 20–40% |
| Attacker wins vs Ambara in rough terrain | 40–55% |
| Columbra Claim wins next to rail | 55–70% |
| Zaporova territories lost to contests | 0.5–2 per game |
| Tavaru Landfalls per game | 2–4 (≤50% of all Landfalls at 6 seats) |
| Pashar Patron count at the end | 1–2 |
| Vantaro interest | 8–15 Gold per game |
| Tarkhan Pillages | 3–6 per game |

## 7. Risks and open questions
1. **Vantaro may be the hidden winner [L].** Information gains value in blind play, and a cash pile hides intent. Watch its win rate first.
2. **Albis's mercenaries could become a perfect deterrent** if the CPU hires only against real threats [M]. If fewer than 30% fight, raise the price to 1.75×.
3. **Samurai's "can't Withdraw"** might be all cost if attackers Assault every time [L]. Fallback: +1 morale and +1 Walls on any region a Samurai army holds.
4. **The Claim definition** belongs to Growth. If discounts lower Claim, Qolla and Columbra must be re-pointed.
5. **The Landfall tie rule:** if same-round landings on one coast go to the trailing nation instead of both, Tavaru loses most of its edge on contested coasts.
6. **Novgara's Veche** is still the most likely to be over-strong (carried over from v1).

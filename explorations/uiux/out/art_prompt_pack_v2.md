# Twilight of the Old World: art and design prompt pack v2

Dec 19, 2026. Matches the holistic redesign v2.0 (simultaneous turns, 11-unit generic roster, 16 nations, 42 cards, 9 estates).

This lists every piece of art and design that the Godot engine will not make for you. The engine already renders the 3D map terrain, region borders, labels, fog, the map shader styles, numbers, timers and text. Everything below is either a painted or drawn asset to slice and import, or a design item such as fonts or textures.

## How to use

1. Paste the **style block** in front of every prompt, then the sheet prompt.
2. Keep the same seed or style reference across a family of sheets (all units, all cards) so the set matches.
3. Save each sheet as `<sheet-id>.png`. The build slices it into `<sheet-id>_<n>.png` in cell order (left to right, top to bottom) and maps the slices to content by the lists here. Keep the order exactly.

**Style block: Field Manual (default, from your design sheet)**

```
Plate from a Victorian military field manual for a fictional 1890s world ("Twilight of the Old World", an invented pastiche of 1890s Europe, Asia, Africa and the Americas with a touch of arcane technology: brass, glass tubes, a faint iridescent glow). Fine pen-and-ink linework with cross-hatching, loose transparent watercolour washes in muted colours (slate blue, sage, ochre, faded brick red, umber, cream), warm off-white laid paper, slight ink bleed, engraved-plate feel. Team colour only as a small wash on a sash, flag or pennant. Arcane effects as a soft teal-violet watercolour bloom. Each cell is a separate centred subject with even padding, no text, no labels, no borders, no watermark, background plain cream paper #F2E9D6 unless the prompt says transparent. Same scale and camera across all cells. Grid as specified, cells exactly equal size.
```

**Ink-only variant** (for the monochrome UI theme, cards in print-and-play, and the rulebook): replace the colour sentence with
`Black pen-and-ink only, cross-hatching and stipple for tone, no colour, white paper.`

**Alternative look** (if you go back to the minimal Bad North style): use the style block from art_prompt_pack.md v1. The sheet prompts below work with either.

**Grid rules**
- 4 × 4 sheets at 2048 × 2048 (512 px cells); 6 × 6 sheets at 3072 × 3072. Wider sheets are noted per prompt.
- Leave unused cells blank ("leave the remaining cells blank").
- Map tokens and icons must read at 48–64 px: big silhouettes, little fine detail, transparent background.
- Anything shown on both the map and in panels gets two sheets: a **portrait** (plate style) and a **token** (top-down tabletop miniature on a round base, transparent).

---

## 1. Military

**units-generic-portrait** (4 × 4, 11 used)
```
Full-body figure plates, three-quarter view facing right, standing on a small ink ground shadow, neutral grey-green uniforms with a blank sash for team colour. Cells: 1 Militia (townsfolk volunteers with old muskets, armbands), 2 Line Infantry (rifle, kepi, greatcoat, in a short rank of three), 3 Light Infantry (skirmisher rifleman kneeling behind a fence), 4 Light Cavalry (lancer on a light horse with pennant), 5 Field Artillery (breech-loading field gun with two gunners and limber), 6 Marines (sailor-soldiers with rifles and a rowing boat behind), 7 Guards (tall elite infantry, plumed helmet, bayonet fixed), 8 Heavy Cavalry (armoured cuirassier with sabre on a heavy horse), 9 Engineers (sappers with pick, gabions and a pontoon section), 10 Battle Mages (officers in long coats holding brass rods that glow teal-violet), 11 Landship (steam armoured land ironclad on tracks, smokestack, riveted brass plates). Leave the remaining cells blank.
```
**units-generic-token** (4 × 4, 11 used): same list, "top-down three-quarter tabletop miniature on a round brass base, readable at 64 px, transparent background".

**units-national-portrait** (4 × 4, 16 used)
```
Full-body figure plates matching the generic units, each a distinctive fictional national variant. Cells: 1 Pike Companies (Alpine pikemen in slashed doublets with steel helmets), 2 Synod Wardens (highland church guards in robes with crosses and carbines), 3 Rail Guns (heavy gun mounted on a railway car), 4 Rocket Battery (wooden rocket frames with a crew, sparks), 5 Samurai (samurai in Meiji-era uniform with katana and rifle), 6 Foundry Guns (heavy steel siege gun, very modern), 7 Royal Marines (red-coated marines with cutlasses), 8 Ushkuiniki (river raiders in fur caps with axes, a longboat behind), 9 Janissaries (elite infantry in tall white felt caps), 10 Silver Guard (Andean guards in silver-plated breastplates), 11 Horse Archers (steppe archer at full gallop), 12 Star Canoe (Polynesian double-hulled voyaging canoe, star-chart sail), 13 Condottieri (mercenary captains in half-armour and bicorne), 14 Balloon Corps (observation balloon with a basket crew and telescope), 15 Dhow (fast lateen-sail dhow with a deck gun), 16 Cossacks (Cossack rider with shashka and fur hat).
```
**units-national-token** (4 × 4, 16 used): same list as tokens.

**ships-portrait** (4 × 4, 8 used)
```
Side-view ship plates on a small stylised ink wave, flags blank for team colour. Cells: 1 Survey Sloop (small single-mast vessel with a surveyor at the rail), 2 Transport (broad steam transport with troops on deck), 3 Frigate (three-mast sailing frigate), 4 Ship of the Line (huge three-deck wooden warship), 5 Monitor (very low armoured hull with one round turret), 6 Ironclad (black armoured steam warship with twin turrets), 7 Pirate Brig (black-sailed brig with a skull pennant), 8 Merchant Convoy (three small cargo steamers together). Leave the remaining cells blank.
```
**ships-token** (4 × 4, 8 used): same list as small top-down miniatures on oval bases, transparent.

**army-markers** (6 × 6, 30 used, transparent, read at 48 px)
```
Small tabletop markers and ink map glyphs on round brass bases. Cells: 1 army standard (blank flag), 2 fleet anchor standard, 3 unit-count plaque (blank brass plate for a number), 4 crossed sabres (battle), 5 meeting engagement (two arrows colliding), 6 melee (three arrows converging), 7 white flag (peace), 8 broken sword (rout), 9 surrender (rifles stacked), 10 shovel and gabion (field works), 11 campfire (stay), 12 boot print (march), 13 double boot print (forced march), 14 siege ladder (storm), 15 encircling arrows (invest / siege), 16 burning haystack (pillage), 17 longboat (landing), 18 retreat arrow with flag (fallback region), 19 chain across water (blockade), 20 shield over a ship (patrol), 21 ship with escort ring (convoy), 22 ship slipping past a rock (evade), 23 skull flag (pirates), 24 sea mine (mines), 25 coastal gun emplacement (coastal battery), 26 occupation flag over a ruined roof (occupied), 27 scorched field (ravaged), 28 sealed envelope with wax (declaration of war), 29 handshake in a laurel (alliance), 30 two banners crossed with a knot (stand ready).
```

**postures-and-approaches** (4 × 4, 8 used, transparent icons)
```
Bold ink emblems on small brass roundels, one idea each. Cells: 1 Assault (charging bayonet arrow straight ahead), 2 Flank (curving arrow around a block), 3 Hold (shield and earthwork), 4 Counter (shield with a returning arrow), 5 Withdraw (arrow bending back behind a line), 6 Reinforce (arrow joining a neighbouring block), 7 Hidden posture (sealed envelope with a question mark shape, no letters), 8 Revealed posture (open envelope). Leave the remaining cells blank.
```

---

## 2. Map pieces (on top of the engine's map)

**buildings-token** (4 × 4, 14 used, top-down miniatures, transparent)
```
Tabletop building miniatures on hex-free round bases, readable at 64 px. Cells: 1 hamlet (tier 1), 2 market town (tier 2), 3 industrial town with chimneys (tier 2 industrial), 4 provincial city (tier 3), 5 grand City with domes and towers, 6 capital palace with flag, 7 star fort, 8 walls and gatehouse, 9 railway station with a short rail stub, 10 harbour with crane (Port), 11 coastal battery (stone emplacement with two guns facing the sea), 12 mine (shaft headframe), 13 academy (observatory dome), 14 wonder scaffolding (half-built structure in scaffolding).
```

**wonders-portrait** (4 × 2 wide sheet, 3072 × 1536, 8 used)
```
Grand plates of fictional technoarcane wonders, each in a landscape vignette. Cells: 1 Cloud Dreadnought (an armoured airship moored to a tower), 2 Aether Telegraph (a lattice tower sending teal-violet signals across the sky), 3 Grand Difference Engine (a cathedral-sized brass calculating engine), 4 Clockwork Legion (rows of brass automaton soldiers in a parade hall), 5 Sky Lighthouse (a lighthouse whose beam pierces cloud), 6 Philosopher's Foundry (a foundry pouring glowing metal under a dome), 7 Great Orrery (a giant mechanical model of the heavens in a glass hall), 8 Mirror of the Fey Court (a vast silver mirror in a moonlit glade).
```
**wonders-token** (4 × 2, 8 used): the same eight as small map miniatures, transparent.

**landmarks** (4 × 2, 5 used, portrait plus token on separate sheets)
```
Cells: 1 Kaleidoscopic Refractions (crystal spires splitting light into colours), 2 Ruins of the Forgotten Empire (overgrown colossal ruins), 3 The Ancient Wall (a cyclopean wall across a valley, faint runes), 4 The Geometric Sealed Door (an impossible geometric door in a cliff), 5 The Hole into the Dark (a perfectly round black pit with mist).
```

**arcane-map** (4 × 4, 14 used, transparent tokens)
```
Cells: 1 hidden circle marker (a ring of standing stones with a question-mark-shaped mist, no letters), 2 Rift (a torn seam of teal-violet light in the ground), 3 Horror strength 3 (a shadowy beast emerging from the Rift), 4 Horror at full strength (a towering many-limbed shadow), 5 Horror target warning (a red-ink crosshair over a roof), 6 strain level 1 (faint violet haze), 7 strain level 3 (cracking violet haze), 8 ward (glowing rune circle), 9 Fey Mist (silver fog with a tiny lantern), 10 Tempest (a storm cloud over waves), 11 Chart (a rolled sea chart with pins), 12 voyage in flight (a small ship with a dotted wake), 13 Settlers (wagon with a family), 14 frontier shed warning (a great-power border post cracking).
```

**circles** (4 × 4, 15 used, emblem roundels)
```
Emblem roundels for the arcane circles, one emblem each in a brass ring. Cells: 1 Sorcerer's Tower, 2 Runecarvers (carved rune stone), 3 Siege Trigonomancers (compass and cannon), 4 Necromancers (skull and lantern), 5 Druid Circle (oak and sickle), 6 Fey Grove (silver moth and moon), 7 Storm-Callers (lightning over a sail), 8 Shamanic Council (drum and feathers), 9 Hedge-Wizards (broom and hearth), 10 Alchemists (alembic), 11 Syndicate (masked merchant's scale), 12 Sisterhood (veiled eye), 13 Mind Takers (hand over a sleeping head), 14 Clerics' Order (bell and censer), 15 Wizard University (book and orrery).
```

**relics** (4 × 4, 4 used now, spare cells for later finds)
```
Precious object studies on velvet, glowing faintly. Cells: 1 Saint's Finger (gilded reliquary with a bone), 2 Iron Crown (a dark iron crown with jewels), 3 Drowned Bell (a barnacled bronze bell), 4 Star Chart (a brass-bound celestial chart). Leave the remaining cells blank.
```

**finds** (4 × 4, 8 used)
```
Small vignette plates of discoveries. Cells: 1 Lost Library (a ruined library with a shaft of light), 2 Old Map (a torn map under a lamp), 3 Folded Hour (a pocket watch folding in on itself), 4 Living Legend (a lone hero with a glowing sword on a hill), 5 Colony Lead (a native guide pointing to a far coast), 6 Gold seam (miners and a glint), 7 Ancient cache (a chest in a tomb), 8 Strange beast (a naturalist sketching an impossible animal).
```

**neutrals-and-great-powers** (4 × 4, 9 used)
```
Crest roundels and small capital miniatures for non-player polities. Cells: 1 city-state crest (tower), 2 neutral kingdom crest (crown on a shield), 3 great power crest (double-headed eagle, faded), 4 declining great power crest (the same eagle cracked and greying), 5 Patron ribbon (a ribbon tying two shields), 6 city-state miniature, 7 kingdom capital miniature, 8 great-power capital miniature (vast palace), 9 pirate haven (cove with black flags).
```

---

## 3. Nations

**nation-crests** (4 × 4, 16 used): see the sheet prompt below. **nation-flags** (4 × 4, 16 used): the same nations as flags on poles, waving, transparent.
```
Heraldic crests, each a shield with supporters and a ribbon left blank for a name, field-manual engraving with watercolour. Cells: 1 Albis (Alpine republic: crossed halberds under a mountain), 2 Ambara (highland empire: lion with a cross-staff), 3 Columbra (frontier republic: locomotive and star), 4 Hanlin (celestial empire: dragon around a pearl), 5 Kaisen (island empire: chrysanthemum and katana), 6 Kesselmark (iron kingdom: eagle on an anvil), 7 Morwen (maritime kingdom: lion and trident), 8 Novgara (merchant republic: bell over a river), 9 Pashar (sultanate: crescent and caravan), 10 Qolla (silver mountain empire: sun over a peak), 11 Tarkhan (steppe khanate: horse and bow), 12 Tavaru (island voyagers: star and outrigger), 13 Vantaro (bankers' republic: winged lion holding a ledger), 14 Vellaine (court kingdom: lily and mirror), 15 Zanjar (monsoon sultanate: dhow and clove), 16 Zaporova (free host: crossed sabres and wagon wheel).
```

**nation-leaders** (4 × 4, 16 used): one invented ruler portrait per nation, bust in an oval frame, same order as the crests. Keep every face invented; no real historical people.

**nation-landscapes** (4 × 4, 16 used): a small homeland vignette per nation in the crest order (Alpine valley, highland monastery, rail frontier town, river terraces with pagodas, castle town by the sea, smoking foundry valley, white-cliff harbour, river trading city with kremlin walls, desert caravanserai, silver-mountain city, steppe camp with yurts, island lagoon, lagoon city of banks, palace gardens, spice harbour, river island fortress camp).

---

## 4. Society and politics

**estates-portrait** (4 × 4, 9 used)
```
Half-length portrait plates of the nine estates as allegorical figures. Cells: 1 Crown (a monarch's chamberlain with orb and seal), 2 Nobility (a landowner in riding coat with hounds), 3 Clergy (a bishop with a censer), 4 Merchants (a banker with ledger and scales), 5 Workers (a foundry worker with hammer and union sash), 6 Academy (a professor with an orrery), 7 Army (a general with a field telescope), 8 Admiralty (an admiral with a sextant), 9 Chancery (a spymaster half in shadow with a sealed letter). Leave the remaining cells blank.
```
**estates-emblem** (4 × 4, 9 used): the same nine as small emblem roundels (orb, hounds' head, censer, scales, hammer, orrery, telescope, anchor and sextant, sealed letter), transparent.

**fourth-energy-routes** (4 × 4, 9 used)
```
Ornate award medallions, one per development route, brass and enamel. Cells: 1 Minister (seal of office), 2 Imperial Court (four city towers in a ring), 3 Mass Production (cog with three chimneys), 4 Royal Society (telescope over a globe), 5 Chartered Company (ship and ledger), 6 General Staff (map table with pins), 7 Naval Ministry (anchor in a laurel), 8 Synod's Blessing (bell over a closed Rift), 9 Bureau of Information (eye on a file folder).
```

**diet-and-laws** (4 × 4, 14 used)
```
Cells: 1 Diet chamber (a domed parliament hall, wide), 2 secret ballot urn, 3 ballot tokens in two colours, 4 gavel, 5 law scroll with seal, 6 repealed law (torn scroll), 7 petition (ribboned letter), 8 Complaint (crumpled letter with a red mark), 9 Support pip (small laurel), 10 Grip meter end-cap (iron gauntlet), 11 Unrest (raised fists), 12 Restless (a wavering banner), 13 Loyal (a steady banner), 14 Defection (a banner being swapped).
```

**issues** (4 × 4, 12 used)
```
Small dramatic vignettes for crisis cards. Cells: 1 Agitators (a speaker on a crate), 2 Bread Riots (crowd at a bakery), 3 Debt Due (a bailiff with a bill), 4 Demonic Breach (a violet crack in a cathedral floor), 5 Fey Debt (a silver contract signed in light), 6 Hex (a doll with pins), 7 Magical Incident (an exploded laboratory), 8 Mobilization (posters and marching recruits), 9 Mutiny (soldiers throwing down rifles), 10 Nationalist Surge (flags and torches), 11 Scandal (a newspaper with a portrait torn), 12 Strike (factory gates shut, pickets).
```

---

## 5. Intrigue

**spy-ops** (4 × 4, 13 used)
```
Ink vignette icons for intrigue, readable at 64 px. Cells: 1 agent (figure in a long coat and hat), 2 network (map pins joined by thread), 3 Dossier (a file with a ribbon), 4 Steal (a gloved hand taking coins), 5 Incite (a lit fuse in a crowd), 6 Sabotage (a wrench in gears), 7 Reconnoitre (spyglass over a camp), 8 Sabotage Fleet (a diver planting a charge on a hull), 9 Sweep (a lantern sweeping shadows), 10 Watch post (an eye in a window), 11 Exposed (a spotlight on a spy), 12 Security (a locked strongbox), 13 Grievance (a torn treaty). Leave the remaining cells blank.
```

---

## 6. Economy

**resources** (4 × 4, 14 used, icons, transparent)
```
Bold ink-and-wash resource icons, readable at 24 px and 64 px. Cells: 1 Gold (stack of coins), 2 Grain (wheat sheaf), 3 Materiel (ingots and crate), 4 Luxuries (perfume flask and silk), 5 Works (cog), 6 Energy (a wax seal with a crown), 7 Renown (laurel wreath), 8 VP (a medal on a ribbon), 9 weariness (a worn boot), 10 strain (violet crack), 11 mage (pointed hat with a star), 12 route (a ship and a road joined), 13 warehouse (a stacked barn), 14 debt (a chained ledger).
```

**market** (4 × 2, 6 used)
```
Cells: 1 market hall (exchange floor with traders, wide), 2 price up (a rising ink arrow on a ticker tape), 3 price down, 4 Glut (overflowing warehouse), 5 Embargo (a closed harbour boom), 6 Concession (a signed lease with a mine behind).
```

---

## 6b. Icon set (HUD, tooltips, card text)

These are the small symbols that sit next to numbers and inside card text. They need a stricter prompt than the art sheets, so use this **icon style block** in place of the main one:

```
Game UI icon sheet in a Victorian field-manual style: bold single-weight ink line with one flat watercolour accent colour per icon (slate blue, sage, ochre, faded brick red or teal-violet), simple filled silhouette that reads at 20 px, no fine hatching, no text, no letters, no numbers, centred with even padding, transparent background. Same line weight and optical size across all cells. Grid as specified, cells exactly equal size.
```

Make every icon sheet twice: once with the accent colour and once in **pure ink** (black on transparent), so the build can tint them for team colours, disabled states and the ink theme. Export at 128 px cells; the engine downsizes to 20, 32 and 48 px.

**icons-resources** (4 × 4, 16 used)
```
Cells: 1 Gold (three stacked coins), 2 Grain (wheat sheaf), 3 Materiel (two ingots on a crate), 4 Luxuries (perfume flask with a silk ribbon), 5 Works (cog), 6 Energy (crowned wax seal), 7 Energy spent (cracked wax seal), 8 Renown (laurel wreath), 9 VP (medal on a ribbon), 10 projected VP (medal outline, dashed), 11 mage (pointed hat with a star), 12 agent (hat and turned-up collar), 13 ship count (small hull), 14 unit count (three helmet tops in a row), 15 warehouse capacity (barn), 16 debt (ledger with a chain).
```

**icons-ledgers-and-scoring** (4 × 4, 13 used)
```
Cells: 1 Conquest Ledger (sabre through a laurel), 2 Commerce Ledger (ship over scales), 3 Grandeur Ledger (column and pediment), 4 Discovery Ledger (compass rose), 5 Ambition (star over a road), 6 Realm (crown over a map), 7 Petition met (ribboned letter with a tick shape made of a quill stroke), 8 Award (rosette), 9 Coast Primacy (lighthouse), 10 Intelligence (eye in a keyhole), 11 locked points (padlock), 12 at-risk points (open padlock), 13 Standing / rank (podium). Leave the remaining cells blank.
```

**icons-actions** (6 × 6, 30 used; the verbs on card faces and the action bar)
```
Cells: 1 Work (hammer), 2 Harvest (sickle), 3 Build (trowel and brick), 4 Muster (raised rifle), 5 Commission (scaffold with a crane), 6 Govern / Law (scroll with seal), 7 Settle (wagon), 8 Survey (theodolite), 9 Delve (lantern in a cave mouth), 10 Chart (rolled chart with a pin), 11 Voyage (ship with dotted wake), 12 Sway (envoy's letter with ribbon), 13 Open route (two harbours joined by a line), 14 Embargo (closed boom across water), 15 Trade / sell (coin leaving a hand), 16 Buy (coin entering a hand), 17 Draw a card (card with an arrow), 18 Prepare (card with a bookmark), 19 Retire a card (card into a fire), 20 Upgrade a card (card with a brass rivet), 21 Calm (dove), 22 Cast a rite (glowing hand), 23 Overchannel (hand with a crack of light), 24 Invoke relic (relic with rays), 25 Recruit agent (hat with a plus), 26 Infiltrate (figure through a door), 27 Declare war (sealed envelope with sabre), 28 Offer peace (white flag), 29 Ally (handshake), 30 Ready (pressed wax seal).
```

**icons-status** (6 × 6, 28 used; region, army and nation states)
```
Cells: 1 at war (crossed sabres), 2 at peace (olive branch), 3 truce (hourglass with olive), 4 allied (linked rings), 5 Stand Ready (bugle), 6 occupied (flag on a ruined roof), 7 Ravaged (scorched field), 8 besieged (ring of arrows around a tower), 9 Restless (wavering banner), 10 Loyal (steady banner), 11 Unrest (raised fist), 12 Grip (iron gauntlet), 13 Lean toward a rival (tilted scale), 14 Warded (rune circle), 15 strain (violet crack), 16 Rift (torn seam), 17 Horror target (red crosshair over roof), 18 blockaded (chain across water), 19 pirate-threatened (skull pennant), 20 cut off / unsupplied (broken road), 21 recently taken (hourglass on a flag), 22 Grievance (torn treaty), 23 casus belli (gauntlet thrown down), 24 weariness (worn boot), 25 Glut (overflowing crate), 26 Patron (ribbon binding two shields), 27 neutral garrison (watchtower), 28 hidden / unknown (folded paper, no marks).
```

**icons-terrain-and-regions** (4 × 4, 16 used)
```
Cells: 1 open (grassland), 2 forest, 3 hills, 4 mountain, 5 marsh, 6 jungle, 7 steppe, 8 city, 9 fort, 10 coast, 11 river crossing, 12 wild land, 13 Rural tag (fields), 14 Industrial tag (chimneys), 15 Frontier tag (palisade), 16 Port tag (anchor).
```

**icons-tiers-and-buildings** (4 × 4, 12 used)
```
Cells: 1 tier 1 (single house), 2 tier 2 (two houses), 3 tier 3 (three houses with a tower), 4 City (domes), 5 capital (crown on a tower), 6 Fort (star fort), 7 Walls (crenellations), 8 Rail (rail and sleepers), 9 Port (crane and anchor), 10 Coastal Battery (gun in an emplacement), 11 Academy (observatory dome), 12 Wonder (pediment with a star). Leave the remaining cells blank.
```

**icons-military-stats** (4 × 4, 16 used; the unit panel and battle readout)
```
Cells: 1 Power (fist), 2 Morale (heart with a banner), 3 Size (stacked squares), 4 Guns (shell), 5 Hull (ship's ribs), 6 Carry (crate on a hull), 7 edge (small arrowhead up), 8 cover (sandbags), 9 works level (gabion), 10 siege progress (cracking wall), 11 war score (scales with a sabre), 12 upkeep (bread loaf), 13 move tick 1 (single chevron), 14 move tick 2 (double chevron), 15 surrender (stacked rifles), 16 fallback region (arrow to a flag).
```

**icons-keywords** (4 × 4, 16 used; unit and card keywords)
```
Cells: 1 Home Guard (house with a rifle), 2 Rough-trained (boot on a rock), 3 Scout (spyglass), 4 Raider (torch), 5 Breach (cracked wall), 6 Marine (anchor with a rifle), 7 Colonial (palm and pith helmet), 8 Anchor (an anchor in a square: holds the line), 9 Shock (charging horse head), 10 Sapper (pick and shovel), 11 Arcane (rune star), 12 Engine (piston), 13 Heavy (weight), 14 Retain (pin through a card), 15 Exhaust (card with a burning edge), 16 Upgraded (brass rivet).
```

**icons-estates-and-politics** (4 × 4, 15 used)
```
Cells: 1 Crown (orb), 2 Nobility (hound's head), 3 Clergy (censer), 4 Merchants (scales), 5 Workers (hammer), 6 Academy (orrery), 7 Army (field telescope), 8 Admiralty (anchor and sextant), 9 Chancery (sealed letter), 10 Support (laurel pip), 11 Complaint (crumpled letter), 12 Minister (seal of office), 13 Diet (domed hall), 14 vote for (raised hand), 15 vote against (lowered hand).
```

**icons-resolve-and-timing** (4 × 4, 12 used; the reveal bar and the round tracker)
```
Cells: 1 Plan (quill over a map), 2 Reveal (envelope opening), 3 Accords (handshake), 4 Home (hearth), 5 Claims (surveyor's flag), 6 Influence (envoy's letter), 7 Movement and Battles (crossed sabres), 8 Market (scales), 9 Upkeep (ledger), 10 Diet (domed hall), 11 round timer (pocket watch), 12 waiting on players (candle burning low). Leave the remaining cells blank.
```

**icons-notifications** (4 × 4, 12 used; telegram and dispatch tray headers)
```
Cells: 1 telegram (telegraph key), 2 dispatch (satchel), 3 find (open chest), 4 peace offer (dove with a letter), 5 call to arms (bugle), 6 war measure offer (stamped order), 7 card offer (card fan), 8 warning (exclamation-shaped torch, no letters), 9 battle report (torn flag), 10 spy report (eye), 11 market report (ticker tape), 12 Horror warning (violet eye).
```

**icons-nations-small** (4 × 4, 16 used): the 16 nation crests simplified to a single emblem each (halberds, lion, locomotive, dragon, chrysanthemum, anvil eagle, trident, bell, crescent, sun peak, horse, star outrigger, winged lion, lily, dhow, crossed sabres), same order as nation-crests, readable at 24 px.

**icons-ops** use the spy-ops sheet in section 5, redrawn in the icon style block.

---

## 7. Cards

**Card frames** (one 4 × 2 sheet, 3072 × 1536, 8 frames, card ratio 5:7 per cell)
```
Empty card frames in field-manual style: an engraved double-rule border on cream paper, a corner wax-seal roundel for cost, a title band, an art window (upper 55%), a type ribbon and a text box. No text. Cells: 1 Land card (green-grey wash band), 2 Court card (slate blue band), 3 Rare Court card (slate band with gold leaf corners), 4 Issue (dusty red band, torn edge), 5 Find (sepia band with a compass corner), 6 Rite (violet band with a rune corner), 7 Signature (gilt band with a crest socket), 8 Card back (crossed eagle and compass medallion on a dense guilloche pattern).
```
Also make: **card-upgraded-overlay** (a "+" brass rivet and gold edge glow, transparent), **step-glyphs** (4 × 2: seven small roundels for the resolve steps 0 Accords (handshake), 1 Home (hearth), 2 Claims (surveyor's flag), 3 Influence (envoy's letter), 4 Movement and Battles (crossed sabres), 5 Market (scales), D Desk (quill)), and **keywords** (Retain: a pin through paper; Exhaust: a burning edge).

**card-art-1..3** (3 sheets of 4 × 4 = 42 cells, art windows only, landscape 4:3 per cell)
```
Card art vignettes, landscape crop, no text. Sheet 1 cells: 1 Administration (clerks at desks under a clock), 2 Muster the Reserves (reservists collecting rifles at a depot), 3 Drill (soldiers drilling on a parade ground), 4 Forced March (a column marching through rain at night), 5 Staff College (officers around a map table), 6 Land Grant (a surveyor handing a deed to a settler), 7 Feudal Levy (a lord's retainers with pitchforks and old muskets), 8 Hereditary Estates (a manor house over golden fields), 9 Trade Fair (striped stalls and crowds), 10 Charter (a royal charter with a ship behind), 11 Speculation (traders shouting in an exchange), 12 Foundry Contract (a gun barrel being cast), 13 Rail Bonds (a bond certificate over a new railway), 14 Mass Production (an assembly line of shells), 15 Overtime (workers under gaslight at night), 16 Union Pact (workers and an owner shaking hands).
Sheet 2 cells: 1 Cooperatives (farmers sharing a threshing machine), 2 Sermon (a preacher in a packed church), 3 Charity (nuns handing out bread), 4 Sanctuary (a walled abbey with a warding light), 5 Lecture Circuit (a lecturer with lantern slides), 6 Expedition Grant (explorers setting off with mules), 7 Polytechnic (students around an engine model), 8 Royal Decree (a herald reading a proclamation), 9 Envoys (diplomats arriving by carriage), 10 Coronation (a crown lowered in a cathedral), 11 Hydrographic Survey (a sloop sounding the depth), 12 Naval Estimates (admirals over ship plans), 13 Sealed Orders (an officer opening a sealed envelope), 14 Black Chamber (codebreakers by candlelight), 15 Secret Police (agents raiding an apartment at dawn), 16 War Bonds (a poster and a queue at a bank).
Sheet 3 cells: 1 War Taxes (a tax collector and grumbling merchants), 2 Call to Arms (a recruiting sergeant in a square), 3 Levée en Masse (a whole town arming), 4 Patriotic Appeal (a crowd cheering a balcony speech), 5 Martial Law (soldiers posting notices), 6 Total War (factories, trains and troops at full tilt under a red sky), 7 Lost Library, 8 Old Map, 9 Folded Hour, 10 Living Legend (reuse the find compositions as cropped card art), 11 Run the Blockade (a fast steamer slipping past warships at night), 12 Mines (sailors lowering a sea mine), 13 Bombardment (shells bursting on a fort), 14 Mobilise (a regiment marching off with flags). Leave the remaining cells blank.
```
**signature-card-art** (4 × 4, 16 used): one card art per nation, in crest order, showing that nation's signature act (Albis: neutral envoys between two armies; Ambara: monks on a fortified pass; Columbra: rails laid toward a sunset; Hanlin: tribute barges arriving; Kaisen: samurai trading swords for rifles; Kesselmark: guns loaded onto export ships; Morwen: a fleet in line ahead; Novgara: citizens ringing the assembly bell; Pashar: a firman read to janissaries; Qolla: silver llama trains on a mountain road; Tarkhan: riders sweeping past a burning granary; Tavaru: canoes steering by the stars; Vantaro: a banker lending to a king; Vellaine: a glittering salon; Zanjar: monsoon sails at full stretch; Zaporova: wagons circling on a new frontier).

**rite-card-art** (4 × 4, 15 used): one per circle, in the circles order, showing the rite being cast.

---

## 8. Interface (field-manual theme)

**ui-panels** (one 3072 × 3072 sheet, 9-slice friendly)
```
Field-manual interface parts on transparent background, designed for 9-slice stretching (plain centres, decorated corners): 1 panel (cream paper, double engraved rule), 2 panel header band (ink-ruled with corner flourishes), 3 telegram slip (torn-edge yellowed paper with a printed header bar, no text), 4 dispatch tray (wooden tray with brass corners), 5 tooltip (small paper tag with string), 6 button normal (paper with double rule), 7 button pressed (ink-filled), 8 button disabled (faded), 9 tab (folder tab), 10 scroll bar (brass rail with a rivet thumb), 11 checkbox and radio (ink box and tick), 12 progress bar (ruled tube with watercolour fill), 13 divider (ink rule with a centre diamond), 14 corner ornament set (four corners), 15 wax seal blank (for Energy), 16 seal pressed (for Ready).
```
**ui-cartouches** (4 × 2): 1 title cartouche (ornate empty frame with eagle crest top), 2 nation nameplate (banner with blank space), 3 round counter (Roman-numeral dial blank), 4 era plate (blank stone tablet), 5 standings frame, 6 corps table frame, 7 compass rose (for the map corner), 8 map scale bar.
**ui-cursors** (4 × 2, 32 px and 64 px versions): pointer (fountain pen nib), hand (gloved hand), target (ink crosshair), drag card (pinched card), move army (boot), attack (sabre), spy (eye), forbidden (blotted nib).
**reveal-banners** (4 × 2, wide strips): one ink-ruled banner per resolve step (Accords, Home, Claims, Influence, Movement and Battles, Market) plus Upkeep and Diet, each with a small vignette on the left and blank space for text.
**era-title-cards** (2 × 2, wide 16:9): the four eras as watercolour panoramas (dawn over old monarchies, smoke over new industry, a grand exhibition under airships, twilight with a cracked great-power palace).
**phase-screens** (2 × 2, 16:9): Plan (a war-room desk with orders), Reveal (envelopes flipping open), hand-over screen for hot-seat (a closed door with a brass knocker), Ready-wait (a clock face with all-but-one candles lit).

## 9. Key art and screens (16:9, 3840 × 2160 each)

1. **Title screen / key art:** a twilight panorama of an old empire's capital as railways, airships and a glowing Rift crowd the horizon; an eagle crest above.
2. **Main menu backdrop:** the cartographer's war-room desk with the field manual open, map, compass and wax seals.
3. **Loading screens** (6): a battle plate, a harbour blockade with coastal guns, a Diet session, a spy's study, an expedition landing, a Horror rising from a Rift.
4. **Victory** (one per plan: war, explore, build, trade) and **defeat** plates.
5. **Final Session** plate: a grand hall with nations' banners hung by rank.
6. **Lobby backdrop:** a long table with empty chairs and nation place cards.

## 10. Branding and type

- **Logo:** "Twilight of the Old World" wordmark in engraved serif with the eagle crest, plus a monogram (T over an eagle) for the app icon. Prompt: `Engraved wordmark for a Victorian strategy game titled "Twilight of the Old World", high-contrast serif capitals with fine hairlines, a small eagle crest and ribbon, ink on cream, centred, transparent background.` (Fix the lettering by hand afterwards; image models misspell.)
- **App icons:** 1024 px eagle-and-compass monogram on cream and on ink.
- **Fonts (not generated, licensed):** IM Fell English and IM Fell English SC for headings and card titles; a readable companion for body text such as EB Garamond or Crimson Pro; a typewriter face such as Courier Prime for telegrams. All are open-licence.
- **Textures (generate as tileable 2048 px):** laid paper, aged paper with foxing, map parchment, ink wash, wood desk, brass plate, wax.
- **Colour palette card:** cream #F2E9D6, ink #2B2620, slate blue #33475F, faded brick #8E3B2E, sage #7D8B68, ochre #B88A3E, umber #5A5044, arcane teal-violet #6E7FB8; eight team colours tuned to read on cream.

## 11. Rulebook and marketing (optional)

- **Field manual rulebook plates:** the two sheets you made as the model; add plates for the round (Plan, Reveal, the six resolve steps), the posture table, the tie ladder, the 4th-Energy routes and the market.
- **Store capsule art:** 460 × 215, 616 × 353, 1232 × 706 and a 3840 × 1240 banner from the key art.
- **Trailer storyboard frames:** 8 frames following one round from secret plans to the reveal.

## 12. Checklist (sheet IDs)

units-generic-portrait, units-generic-token, units-national-portrait, units-national-token, ships-portrait, ships-token, army-markers, postures-and-approaches, buildings-token, wonders-portrait, wonders-token, landmarks (portrait + token), arcane-map, circles, relics, finds, neutrals-and-great-powers, nation-crests, nation-flags, nation-leaders, nation-landscapes, estates-portrait, estates-emblem, fourth-energy-routes, diet-and-laws, issues, spy-ops, resources, market, icons-resources, icons-ledgers-and-scoring, icons-actions, icons-status, icons-terrain-and-regions, icons-tiers-and-buildings, icons-military-stats, icons-keywords, icons-estates-and-politics, icons-resolve-and-timing, icons-notifications, icons-nations-small (each in colour and pure ink), card-frames, card-upgraded-overlay, step-glyphs, keywords, card-art-1, card-art-2, card-art-3, signature-card-art, rite-card-art, ui-panels, ui-cartouches, ui-cursors, reveal-banners, era-title-cards, phase-screens, key art set (§9), logo and icons, textures, palette card.

**Not needed as art** (the engine makes these): map terrain and coasts, region borders and fills, rivers, labels, fog of war, map style shaders, unit-count numbers, timers, charts and bars, damage numbers, the card text and costs.

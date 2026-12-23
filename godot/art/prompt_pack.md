# Twilight of the Old World: art prompt pack

Dec 18, 2026 · @daniel

Every asset the game needs, as prompts for grids of 2D sprites in the chosen minimal (Bad North-style) look. Each prompt makes one sheet; the grid order and file names let the build slice sheets into sprites automatically.

## How to use

Paste the style block in front of every sheet prompt, then the sheet prompt itself. Keep the seed or style reference the same across a family of sheets (all units, all cards) so the set matches.

**Style block (prefix for every prompt) — current direction: minimal, Bad North-style:**

```
Sprite sheet, minimal low-poly 2D game art for a late-19th-century fictional world ("Twilight of the Old World"): an invented pastiche of 1890s Europe, Asia, Africa and the Americas with a touch of arcane technology (brass, glass tubes, a faint iridescent glow). Soft simple shapes with few facets, no ink outlines, flat matte shading with gentle ambient occlusion, light from the top-left, a quiet muted palette (sage, moss, slate blue, sand, chalk white, muted brick red) with team colours as small accents only, arcane effects as a soft teal-violet glow. Calm and uncluttered, like a Scandinavian tabletop diorama. Each cell is a separate centred sprite with even padding, no text, no borders, no watermark, plain flat background #EDEAE3 unless the prompt says transparent. Same scale and camera across all cells. Grid as specified, cells exactly equal size.
```

*Earlier direction (kept for reference): cel-shaded lithograph — bold 3 px ink outlines, two-tone cel shading plus one highlight, ochre / oxblood / prussian blue / sage / slate / ivory palette, parchment background #F0E6D2.*

**Grid rules**

- Sheets are square: 2048 × 2048 for a 4 × 4 grid (512 px cells), 3072 × 3072 for a 6 × 6 grid. Wider sheets are noted per prompt.
- Cells are read left to right, top to bottom. The lists below are in that order, so cell 1 is top-left.
- Empty cells at the end of a sheet are fine; ask for “leave the remaining cells blank”.
- Map tokens and icons should read at 64 px: big silhouettes, no fine detail.

**File names:** save each sheet as `<sheet-id>.png` (the IDs are in the checklist at the end). The build slices `<sheet-id>.png` into `<sheet-id>_<n>.png` in cell order and maps them to content by the lists here, so keep the order exactly.

**Variants:** for anything shown both on the map and in panels (units, ships, buildings), the prompts ask for a map token and a portrait as separate sheets.

## Units and ships

**units-generic-portrait** (4 × 4, 12 used)

```
Full-body portraits of soldiers and war machines, three-quarter view facing right, standing on a small ground shadow, neutral grey-green uniforms with a blank sash for team colour. Cells in order: 1 Levy (peasant militia with old muskets and pitchforks), 2 Conscripts (line infantry, rifles, kepi), 3 Jager (green-coated skirmisher rifleman, kneeling), 4 Uhlans (lancer on horseback with pennant), 5 Grenadiers (tall elite infantry, bearskin cap, bayonet), 6 Cuirassiers (armoured heavy cavalry, breastplate, sabre), 7 Mamluks (ornate Middle-Eastern heavy cavalry, scimitar, mail), 8 Artillery (field cannon with two gunners), 9 Landship (steam-powered armoured land ironclad on tracks, smokestack, brass), 10 Battle Wizards (robed mages in military coats with glowing iridescent rods), 11 Giant for Hire (huge bearded giant with a cart-axle club, mercenary harness), 12 Legend (lone heroic figure in a long coat with a glowing relic sword). Leave the remaining cells blank.
```

**units-generic-token** (4 × 4, 12 used): the same prompt, but “top-down three-quarter tabletop miniature on a round brass base, readable at 64 px, transparent background”.

**units-national-portrait-1 / -2** (4 × 4 each, 28 used)

```
Full-body portraits in the same style as the generic units, each a distinctive fictional national unit. Sheet 1 cells: 1 Free Pike Companies (Alpine pikemen in slashed doublets and modern helmets), 2 Mountain Gunners (Alpine mountain artillery on mule), 3 Highland Spearmen (Ethiopian-inspired highland warriors with shields and rifles), 4 Synod Wardens (robed church guards with ornate crosses and carbines), 5 Rail Guns (huge railway artillery car), 6 Frontier Rangers (buckskin frontier riflemen with wide hats), 7 Bannermen (Qing-style banner troops with flags on their backs), 8 Rocket Batteries (rocket launcher frames with crews), 9 Samurai Retainers (samurai in Meiji-era uniform with katana and rifle), 10 Onmyoji (court sorcerers with paper charms glowing iridescent), 11 Foundry Guns (heavy steel breech-loading guns), 12 Steam Walkers (two-legged brass steam walking machine), 13 Royal Marines (red-coated marines with boarding cutlasses), 14 Ushkuiniki (river raiders in fur caps with boat axes), 15 Janissaries (Ottoman-style elite infantry, tall white caps), 16 Akinci Raiders (light horse raiders with bows and sabres).
Sheet 2 cells: 1 Mountain Runners (Andean messengers-turned-skirmishers with slings and rifles), 2 Silver Guard (Andean guard in silver-plated armour), 3 Horse Archers (steppe horse archer at full gallop), 4 Kheshig Guard (steppe imperial guard cavalry, lamellar armour), 5 Tattooed Warriors (Polynesian-inspired warriors with tattoos and clubs), 6 Musketeers of the Crown (French-inspired royal musketeers, plumed hats), 7 Balloon Corps (observation balloon with a basket crew), 8 Askari (East African colonial-era riflemen), 9 Cossack Host (Cossack cavalry with shashka), 10 Tachanka Carts (horse-drawn cart with a mounted machine gun), 11 Condottieri (Italian mercenary captains in half-armour), 12 Veche Militia (citizen militia with bell banner). Leave the remaining cells blank.
```

Then **units-national-token-1 / -2** the same way as the generic tokens.

**ships-portrait** (4 × 4, 14 used)

```
Side-view ship portraits on a small stylised wave, flags blank for team colour. Cells: 1 Survey Sloop (small single-mast survey vessel), 2 Packet Schooner (fast two-mast mail schooner), 3 Transport (broad steam transport with troops on deck), 4 Frigate (three-mast sailing frigate), 5 Ship of the Line (huge three-deck wooden warship), 6 Steam Corvette (small steam-sail hybrid with paddle wheel), 7 Ironclad (low black armoured steam warship with turret), 8 Monitor (very low monitor with a single round turret), 9 Galleasses (Venetian oared galleass with guns), 10 Ironclads of the Line (massive steel battleship with twin turrets), 11 Dhow Raiders (fast lateen-sail dhow with gunners), 12 Star Voyager Canoes (Polynesian double-hulled voyaging canoe with star-chart sail), 13 Pirate Brig (black-sailed brig with skull flag), 14 Merchant convoy (three small cargo ships together).
```

**ships-token** (4 × 4, 14 used): the same list as small top-down miniatures on an oval base, transparent background.

**army-markers** (4 × 4)

```
Tabletop markers on round brass bases, readable at 48 px, transparent background: 1 army standard (blank flag on a pole), 2 fleet anchor standard, 3 crossed swords (battle), 4 white flag (truce), 5 broken sword (rout), 6 shovel and gabion (field works), 7 campfire (resting army), 8 boot print (move), 9 burning haystack (raid), 10 siege ladder (storm), 11 longboat (landing), 12 skull flag (pirates), 13 chain across water (blockade), 14 compass rose (voyage), 15 tent with banner (claim), 16 empty brass base.
```

## Map

**terrain-tiles** (4 × 4, seamless)

```
Seamless tileable top-down ground textures for a stylised strategy map, flat lighting, painterly cel-shaded, each cell tiles with itself on all four sides, no objects larger than 1/8 of the cell. Cells: 1 farmland (patchwork fields and hedgerows), 2 grassland plain, 3 temperate forest canopy, 4 rolling hills, 5 rocky mountains with snow caps, 6 wild moor (heather, peat pools), 7 steppe grass, 8 tropical jungle canopy, 9 tea terraces, 10 vineyard rows, 11 sand and dune, 12 marsh, 13 shallow coastal water, 14 deep sea with gentle waves, 15 far-ocean dark sea, 16 ice and tundra.
```

**terrain-props** (4 × 4, transparent): small map decorations to scatter across regions: 1 pine cluster, 2 oak cluster, 3 palm cluster, 4 rocky outcrop, 5 mountain peak, 6 hill mound, 7 windmill, 8 farmhouse, 9 standing stones, 10 ruined tower, 11 lighthouse, 12 fishing boats, 13 smokestack, 14 mine head, 15 oil derrick, 16 wheat sheaves.

**region-vignettes-1 / -2** (6 × 6 each would be too dense, so 4 × 4 twice, 31 used)

```
Small square scene vignettes (landscape, slightly elevated view), one per region type, used on region cards and panels. Sheet 1: 1 Arsenal Town, 2 Breadbasket (golden grain fields), 3 Canal Junction, 4 Cathedral City, 5 Coal Valley (pit heads, slag), 6 Fishing Coast, 7 Forest March, 8 Fortress City, 9 Garrison Town, 10 Hanseatic Harbor (gabled warehouses), 11 Horse Plains, 12 Ironworks (blast furnaces), 13 Market Town, 14 Monastery Valley, 15 Mountain Pass, 16 Naval Base.
Sheet 2: 1 Noble Estates (country manor), 2 Oil Seep (derricks), 3 Old Castle, 4 Old Mint, 5 Pilgrim Shrine, 6 Poor Farm, 7 Railway Hub, 8 Residenz (royal palace capital), 9 Rubber Forest, 10 Spa Town, 11 Spice Coast, 12 Tea Hills, 13 University Town, 14 Vineyard Hills, 15 Wild Moor. Leave the last cell blank.
```

**settlements** (4 × 4, transparent, map scale)

```
Top-down three-quarter miniature settlements on a small earth patch, readable at 64 px. Cells: 1 tier-1 village (European), 2 tier-2 town (European), 3 tier-3 large town (European), 4 City (European, domes and towers), 5 tier-1 village (Eastern), 6 tier-2 town (Eastern), 7 tier-3 town (Eastern), 8 City (Eastern), 9 tier-1 village (tropical), 10 tier-2 town (tropical), 11 tier-3 town (tropical), 12 City (tropical), 13 capital palace, 14 city-state seat (walled town with banner), 15 great power fortress-city, 16 colonial outpost (stockade and flag).
```

**improvements** (4 × 4, transparent): 1 Fort (star fort), 2 Port (quay and cranes), 3 railway segment, 4 railway station, 5 field works (trenches and gabions), 6 warehouse, 7 shipyard, 8 bridge, 9 road, 10 telegraph pole line, 11 border fort tower, 12 lighthouse, 13 customs house, 14 barracks, 15 observatory, 16 ruined city.

**territory-borders** (4 × 4, transparent): decorative border stroke pieces for the organic region outlines: 1–4 straight dashed border segments (owner colour neutral grey), 5–8 corner joints, 9–12 coastline foam segments, 13–16 river segments.

## Cards

Card art is a square illustration that sits inside the card frame. Use one shared prompt prefix for all card sheets:

```
Square card illustrations, each a small quiet scene with 1–3 figures or one striking object, strong simple silhouette, lots of empty space, soft low-poly diorama style with matte shading, muted palette, no text or lettering anywhere.
```

**cards-action-1** (4 × 4): 1 Alchemist’s Gold (alchemist pouring glowing gold), 2 Black Chamber (codebreakers at a candlelit desk), 3 Bonded Warehouses (sealed crates in a customs warehouse), 4 Call-up (recruits queuing at a drum), 5 Cargo Hold (ship hold full of goods), 6 Charity (soup kitchen), 7 Charter (royal charter with wax seal), 8 Conscription Act (posters and a press-gang), 9 Drill (soldiers drilling on a parade ground), 10 Envoys (diplomats bowing in a hall), 11 Expedition Grant (explorers with maps and a purse), 12 Factory Act (inspector in a factory), 13 Folded Hour (pocket watch folding space), 14 Forced Labour (gang laying rails), 15 Forced March (column marching through mud), 16 Foundry Contract (handshake over a cannon barrel).

**cards-action-2** (4 × 4): 1 Giant for Hire, 2 Granary Act (full granary), 3 Hunting Party (nobles with hounds), 4 Hyperbaric Calculus (engineer with a glowing pressure equation), 5 Informers (whisper in an alley), 6 Invest Abroad (banker over a globe), 7 Land Grant (surveyors staking land), 8 Lecture Circuit (lecturer with a lantern slide), 9 Levy of the Lords (lords leading retainers), 10 Lost Library (books in a ruined vault), 11 Mamluk Regiment, 12 Martial Law (soldiers in a town square at night), 13 Melt the Bells (church bells into a furnace), 14 Mercenary Band (rough mercenaries at a tavern), 15 Ministry (minister at a desk of papers), 16 Missionaries (missionaries on a riverboat).

**cards-action-3** (4 × 4): 1 Nationalize the Foundries, 2 Occult Inquiry (investigators with a candle and a strange sigil), 3 Old Map (map with a glowing route), 4 Overtime (night shift under gas lamps), 5 Patriotic Appeal (orator on a balcony with flags), 6 Rail Bonds (bond certificate and a locomotive), 7 Rationing (ration queue), 8 Rented Barns (barns stuffed with sacks), 9 Requisition (soldiers loading a farm cart), 10 Royal Decree (herald reading a scroll), 11 Secret Police (men in long coats at a door), 12 Seize Private Enterprise (soldiers at factory gates), 13 Sell the Colonies (auction with a colonial map), 14 Sermon (preacher in a pulpit), 15 Smuggled Cargo (rowboat at a cove at night), 16 Strategic Reserve (oil drums and steel ingots in a depot).

**cards-action-4** (4 × 4, 8 used): 1 Survey Ship, 2 The Mathematics of Artillery (gunner with a slide rule and trajectory arcs), 3 Total War (factories and troops under red sky), 4 Trade Fair (busy market pavilions), 5 Translation of Grimoires (scholars with glowing books), 6 Union Pact (workers shaking hands), 7 War Bonds (poster and a queue), 8 War Taxes (tax collector at a door).

**cards-signature** (4 × 4): 1 Admiralty Order, 2 Bank of Vantaro, 3 Daimyo’s Call, 4 Free Companies, 5 Free Steppe, 6 Golden Spike, 7 Grand Cru, 8 Gun Foundry, 9 Highland Synod, 10 Imperial Examination, 11 Imperial Firman, 12 Kurultai, 13 Monsoon Fleet, 14 Silver Mountain, 15 Star Compass, 16 Veche Bell. Each is a proud national scene for its nation (see Nations for the inspirations).

**cards-issue** (4 × 4, 12 used, darker, desaturated): 1 Agitators, 2 Bread Riots, 3 Debt Due, 4 Demonic Breach (a tear in the air with violet light and claws), 5 Fey Debt (a glamoured stranger with a contract), 6 Hex (a crow and a twisted charm), 7 Magical Incident (an alchemy accident), 8 Mobilization (empty fields, men gone), 9 Mutiny, 10 Nationalist Surge (angry crowd with flags), 11 Scandal (newspaper boy and a caricature), 12 Strike (pickets at factory gates).

**card-frames** (4 × 4, transparent, portrait cards at 2:3 inside each cell): 1 region card, 2 action card, 3 signature card, 4 issue card, 5 policy card, 6 war measure card, 7 estate card, 8 card back, 9–16 cost gems and corner badges (Energy 0–3, retain, exhaust, policy, war).

## Nations, estates, circles, landmarks, wonders

The nations are invented; each takes a loose real-world inspiration for costume and architecture.

| Nation | Inspiration |
| --- | --- |
| Albis | Alpine confederation |
| Ambara | Ethiopian highland empire |
| Columbra | young frontier republic |
| Hanlin | Qing-era empire |
| Kaisen | Meiji-era island empire |
| Kesselmark | Prussian industrial kingdom |
| Morwen | maritime island empire |
| Novgara | northern merchant republic |
| Pashar | Ottoman-style sultanate |
| Qolla | Andean empire |
| Tarkhan | steppe khanate |
| Tavaru | Polynesian voyaging league |
| Vantaro | Venetian-style merchant republic |
| Vellaine | French-style monarchy |
| Zanjar | Swahili coast sultanate |
| Zaporova | Cossack hetmanate |

**nation-arms** (4 × 4, transparent): an original coat of arms per nation, in the table order, heraldic shield with one bold charge and a crest, no lettering.

**nation-leaders** (4 × 4): a bust portrait of an invented head of state per nation, in the table order, period dress true to the inspiration, dignified, in the same soft low-poly style, simple and dignified.

**estates** (4 × 4, 10 used): half-figure portraits representing each estate: 1 Academy (professor), 2 Admiralty (admiral), 3 Army (general), 4 Chancery (spymaster-diplomat), 5 Clergy (bishop), 6 Crown (monarch’s chamberlain), 7 Industrialists (factory owner in top hat), 8 Merchants (merchant with ledger), 9 Nobility (landed noble), 10 Workers (foreman with tools).

**circles-sigils-1 / -2** (4 × 4 each, 22 used, transparent, iridescent ink on dark): a round occult sigil per magic circle: Alchemists’ Guild, Assassins’ Guild, Astrologers’ Observatory, Birdman Tribe, Bone-Readers of the Moor, Clerics’ Order, Crow Witches’ Coven, Druid Circle, Fey-Touched Grove, Gunpowder “Wizards”, Hedge-Wizards’ Lodge, Liminal Mathematicians, Mind Takers, Necromancers’ Crypt, Runecarvers’ Hall, Shamanic Council (sheet 1, 16), then Sisterhood of the Veil, Sorcerer’s Tower, Storm-Callers’ Conclave, The Syndicate, Trigonomancers, Wizard University (sheet 2).

**circles-scenes-1 / -2** (same order): a vignette of each circle at work (a figure or group with an iridescent effect).

**landmarks** (4 × 4, 5 used): 1 Kaleidoscopic Refractions (a valley of prisms splitting light), 2 Ruins of the Forgotten Empire (colossal broken statues), 3 The Ancient Wall (endless wall across hills), 4 The Geometric Sealed Door (impossible stone door of nested polygons), 5 The Hole into the Dark (a vast pit with stairs and faint violet glow).

**wonders** (4 × 4, 8 used): 1 Cloud Dreadnought (armoured airship battleship), 2 Aether Telegraph (towers linked by glowing lines), 3 Grand Difference Engine (cathedral-sized calculating engine), 4 Clockwork Legion (rows of brass automaton soldiers), 5 Sky Lighthouse (lighthouse beaming into the clouds), 6 Philosopher’s Foundry (alchemical foundry with a glowing crucible), 7 Great Orrery (giant planetary orrery in a dome), 8 Mirror of the Fey Court (tall mirror showing an otherworldly court).

## Icons

Icons share their own prefix: “Flat minimal game icons, single soft silhouette with at most one inner detail, one muted colour plus white, readable at 32 px, transparent background, no text.”

**icons-resources** (4 × 4): 1 Gold (coin stack), 2 Industry (gear and hammer), 3 Grain (wheat sheaf), 4 Steel (ingots), 5 Fuel (coal lump and oil drop), 6 Luxuries (silk, wine and spice jar), 7 Energy (lightning in a brass gauge), 8 Spies (eye in a keyhole), 9 Mage users (hand with iridescent spark), 10 Renown (laurel wreath), 11 VP (star medal), 12 Discovery (compass), 13 Veil turbulence (torn veil), 14 Supply (crate with ration), 15 Morale (banner), 16 Development (tiered tower).

**icons-enhancements-1 / -2** (4 × 4 each, 26 used), one per enhancement family: arcane (crystal orb), chancery desk (writing desk with seals), counting house (abacus and ledger), cycle (circling arrows of cards), dojo (practice sword rack), draw (fanned cards), foundry (crucible), free (open gate), gold (coin purse), goods (crates), horse fair (horse head), intrigue (masked face), military (crossed rifles), monastery (bell tower), monsoon wharf (wharf with rain cloud), order (scroll with seal), patronage (painter’s palette), renown (trumpet), spies (spyglass), star pilot (star chart), steppe fair (yurt), storage (warehouse), surge (rising flame), veche (assembly bell), works (anvil), workshop (artisan bench).

**icons-awards** (4 × 4): one medal per award: Arcane Patronage, Colonial Empire, Conquests, Contented Realm, Curiosities, Explorers’ Society, Glory, Grand Army, Grand Towns, Greatest Dominion, Kingmaker, Long Peace, Merchant Princes, Patron of the Arts, Spymaster, Workshop of the World.

**icons-policies-tracks** (4 × 4): 1 Bonded Warehouses, 2 Conscription Act, 3 Granary Act, 4 Hyperbaric Calculus, 5 Nationalized Foundries, 6 Strategic Reserve, 7 The Mathematics of Artillery, 8 Total War, 9 Dominion track (map with flag), 10 Development track (tower), 11 Trade network (ship and caravan), 12 Imports, 13 Enhancements, 14 Capstones (crown on a column), 15 Petitions (sealed petition), 16 Conquests held (planted flag).

**icons-status** (4 × 4): 1 unrest (raised fist), 2 restless (frowning mask), 3 cut off (broken chain), 4 blockaded (anchor with an X), 5 at war (crossed swords), 6 truce (white flag), 7 alliance (clasped hands), 8 claim (pinned flag), 9 dormant enhancement (sleeping gear), 10 shortage (empty sack), 11 overflow (spilling sack), 12 hidden circle (closed eye), 13 revealed circle (open eye), 14 voyage at sea (ship and dotted line), 15 pirates near (skull), 16 hungry front (empty bowl).

## UI kit, VFX and key art

**ui-kit-1** (4 × 4, transparent, 9-slice friendly: plain flat centres, ornaments only in corners and edges)

```
UI panels and widgets in a minimal style: soft off-white (#F4F1EA) translucent cards with small rounded corners and a faint shadow, thin charcoal (#2B2A28) accents, no ornament. Cells: 1 large panel frame, 2 small panel frame, 3 tooltip frame, 4 dialog frame with title cartouche, 5 primary button (idle), 6 primary button (hover), 7 primary button (pressed), 8 secondary button, 9 tab (active), 10 tab (inactive), 11 slider track and knob, 12 checkbox (on and off side by side), 13 progress bar frame and fill, 14 ribbon banner for headings, 15 divider ornament, 16 close button.
```

**ui-kit-2** (4 × 4): 1 top bar background strip, 2 hand tray background, 3 ledger table header, 4 ledger row, 5 map compass rose, 6 minimap frame, 7 turn order badge, 8 nation colour plate, 9 VP shield, 10 notification toast, 11 event log scroll, 12 cursor (default), 13 cursor (attack), 14 cursor (move), 15 cursor (sail), 16 cursor (wait hourglass).

**vfx-1** (8 × 4 = 4096 × 2048, transparent, animation frames left to right in each row): row 1 cannon smoke burst (8 frames), row 2 explosion (8), row 3 ship sinking splash (8), row 4 Veil shimmer loop (8, iridescent).

**vfx-2** (8 × 4, transparent): row 1 demonic breach tear opening (8), row 2 voyage wake trail (8), row 3 region taken flag-plant burst (8), row 4 rite sparkles (8).

**key-art** (single images, 16:9 at 3840 × 2160, no text):

1. Landing screen: a twilight panorama of an old-world capital at dusk, airships, smokestacks, a palace, a faint iridescent tear in the sky.
2. Setup screen: a map table with brass instruments, flags and a candle.
3. Loading screen set (4 images): a harbour at dawn, a battlefield at dusk, a council chamber, a wizard tower in a storm.
4. Victory screen: a coronation balcony with fireworks.
5. Defeat screen: a rain-soaked abandoned palace.

**audio note:** not generated here; listed in the implementation plan.

## Sheet checklist

42 sheets plus 9 key-art images. Drop each finished file into `godot/art/sheets/` under its ID; the importer slices it.

| Sheet ID | Grid | Cells used | Priority |
| --- | --- | --- | --- |
| units-generic-portrait | 4 × 4 | 12 | 1 |
| units-generic-token | 4 × 4 | 12 | 1 |
| units-national-portrait-1 | 4 × 4 | 16 | 2 |
| units-national-portrait-2 | 4 × 4 | 12 | 2 |
| units-national-token-1 | 4 × 4 | 16 | 2 |
| units-national-token-2 | 4 × 4 | 12 | 2 |
| ships-portrait | 4 × 4 | 14 | 1 |
| ships-token | 4 × 4 | 14 | 1 |
| army-markers | 4 × 4 | 16 | 1 |
| terrain-tiles | 4 × 4 | 16 | 1 |
| terrain-props | 4 × 4 | 16 | 1 |
| region-vignettes-1 | 4 × 4 | 16 | 2 |
| region-vignettes-2 | 4 × 4 | 15 | 2 |
| settlements | 4 × 4 | 16 | 1 |
| improvements | 4 × 4 | 16 | 1 |
| territory-borders | 4 × 4 | 16 | 3 |
| cards-action-1 | 4 × 4 | 16 | 2 |
| cards-action-2 | 4 × 4 | 16 | 2 |
| cards-action-3 | 4 × 4 | 16 | 2 |
| cards-action-4 | 4 × 4 | 8 | 2 |
| cards-signature | 4 × 4 | 16 | 2 |
| cards-issue | 4 × 4 | 12 | 2 |
| card-frames | 4 × 4 | 16 | 1 |
| nation-arms | 4 × 4 | 16 | 1 |
| nation-leaders | 4 × 4 | 16 | 2 |
| estates | 4 × 4 | 10 | 2 |
| circles-sigils-1 | 4 × 4 | 16 | 2 |
| circles-sigils-2 | 4 × 4 | 6 | 2 |
| circles-scenes-1 | 4 × 4 | 16 | 3 |
| circles-scenes-2 | 4 × 4 | 6 | 3 |
| landmarks | 4 × 4 | 5 | 2 |
| wonders | 4 × 4 | 8 | 2 |
| icons-resources | 4 × 4 | 16 | 1 |
| icons-enhancements-1 | 4 × 4 | 16 | 2 |
| icons-enhancements-2 | 4 × 4 | 10 | 2 |
| icons-awards | 4 × 4 | 16 | 2 |
| icons-policies-tracks | 4 × 4 | 16 | 2 |
| icons-status | 4 × 4 | 16 | 1 |
| ui-kit-1 | 4 × 4 | 16 | 1 |
| ui-kit-2 | 4 × 4 | 16 | 1 |
| vfx-1 | 8 × 4 | 32 | 3 |
| vfx-2 | 8 × 4 | 32 | 3 |

Priority 1 sheets replace every placeholder in the current prototype; priority 2 fills panels and cards; priority 3 is polish.

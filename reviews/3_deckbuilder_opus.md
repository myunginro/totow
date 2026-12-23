# Review 3: the deck as an engine

## Who I am

A deckbuilder and roguelike designer (Dominion, Slay the Spire, Monster Train, Clank!, Aeon's End, Inscryption) who judges a card game by one question: is the deck the heart, or just the menu?

## Verdict

The two-lifecycle split (permanent, growing region cards vs. consumable court cards, §5 "One deck") is a strong idea that I haven't seen done this cleanly in a civ hybrid. As written, though, the deck is mostly a **Works faucet with a menu attached**: the starting deck is too small to shuffle, court cards are potions, issues cost nothing while you have spare hand slots, and the decisions that matter most (building, moving armies, market orders, spying, and above all trade routes) happen off the cards. Fix the deck maths and pull route income back into the cards, and the deck becomes the game's spine and stops being a vestigial interface.

## Strengths

- **Opposite lifecycles are elegant.** Region cards stay and grow; court cards are spent (§5 table). That is Monster Train's "upgrade your champion" crossed with Slay the Spire's potions, and it reads instantly.
- **The map bleeds into the deck.** A Restless region costs 2 Energy to play (§5 "Region cards"). A lost region's card leaves the deck. A University Town adds a draft option (§2 table). This is exactly how a hybrid should work: board state changes card texture.
- **Issues as curses from unhappy estates** (§3 Support table) are the right instinct. They're Slay the Spire's Regret and Doubt, given in-world causes.
- **Old kingdoms run on rot decks** (§15: Decadent Court, Empty Treasury, Pretender to the Throne). Same rules as players, built to decline through their cards. Abnite starting with 2 Decadence (§17) is the player-side mirror. This is the best deck design in the rulebook.
- **Laws leave the deck for the table** (§5 Court cards). This is Slay the Spire's Powers: you pay a tempo cost once for a permanent effect, and it thins you as a side effect.
- **Deck-native nation mechanics already exist.** The Ascended Emperor's guaranteed Program card in every draft, the Encoding Engine's +1 Retain, and Khasadar's Vault of Lore draft bonus all work *through* the deck. They are the templates to copy.
- **Failed orders refund the card to hand** (§4). That's a humane simultaneous-play rule that keeps a card from being wasted to bad luck.

## Clunky

- **The opening deck is a menu, not a deck.** You start with 2 region cards, a Signature and 4 basic court cards (§3): 7 cards, and you draw 5 (§5). The court cards are spent, so by round 3 you are drawing 5 from roughly 4–6 cards. There's no shuffle variance, no "will my Harbour come up," and no texture. Across the opening the deck is a list of buttons.
- **The draft-skip table describes decks that rarely exist.** The brackets run 14/18/22/26/27+ (§4 "The draft"), but drafted court cards are spent on play and laws leave the deck. Only regions, Keep cards, rites and issues accumulate. Most players will sit at 14 or fewer for most of the game, so skipping almost always *pays* 2 Gold. With trade already winning 1.5–2x fair share, "skip, take gold" competes with a random 3-card offer of mostly one-shot vanilla effects, and it often wins. The anti-bloat dial points the wrong way for a deck that thins itself.
- **Keyword sprawl for lifecycles:** Spent (the default), Keep, Retain, Law (to the table), Signature (never spent), and `exhaust` in the code's `CARDS`, which is redundant now that `court_spent` is on. That's five lifecycle states for two kinds of card.
- **The Bazaar has no denial** ("If two nations buy the same card in the same round, both get a copy", §5). That's sensible for simultaneity, but with one rotation a round (V3_STATUS) the shelf goes stale and mostly duplicates the draft at a Gold price. Buying a card for 2–5 Gold competes with the 2 Gold you get for skipping a free one.

## Too complex

- **Three parallel action currencies.** Energy plays cards, spies play intrigue (usually no Energy, §12), and mages plus Veil play rites (§13). Each has its own refill, cap and scarcity. Intrigue in particular is a second hand that skips the deck's main constraint, so Energy never has to choose between "sabotage a rival" and "produce."
- **Region-card value depends on geometry you can't see in your hand.** One card per region, whether it has 2 territories or 5 (§2), and Produce fires the whole region. A 5-territory region's Produce can be worth triple a 2-territory one, and the gap comes from worldgen, not from your choices. Expanding into a new region *adds* a weak 1-territory card to the deck. That's an interesting tension, but expansion placement is random (§7), so it's dilution you can't plan around.

## Too simple

- **The four region actions are the same on every card.** Produce, Muster, Trade and Expand (§5) are printed identically on a mining valley and a port. Territory type changes the *output* but never the *verbs*. Each turn's decision collapses to "Produce my best 2–3 regions," with Muster or Expand as exceptions.
- **The court pool is vanilla.** Of the 62 entries in `CARDS`, most are "+N of something": Factory Act (+4 Works), Royal Decree (+3 Works, Calm 1), Ministry (+2 Gold, +1 Works), War Taxes (+4 Gold), Trade Fair, Overtime. Almost nothing triggers on *other* cards ("when you Produce a Mine region…", "your next Muster…"), so there are no combo turns and no engines. Draw cards like Lost Library (draw 3), Lecture Circuit (draw 2) and the Wizard University rite are traps: Energy is the binding limit (3, 4 at most), so extra cards mostly can't be played.
- **Issues are toothless.** The rulebook says issues "clog your hand until resolved" (§5) but never says how a player resolves one. Only Clerics' Order, Saint's Finger and `purge` cards remove them. Worse, you draw 5 and play 3, so the two dead slots absorb one or two issues *for free*. A curse that only fills a slot you weren't going to use isn't a curse.

## Poorly integrated

- **Trade bypasses the deck. This is why trade wins.** One Trade play opens a route that pays 2 Gold plus a good *every round, forever*, with no consent needed (§6), and it also feeds Commerce VP (+2 per nation route, §16) and the Merchants road (§14). Compare Produce, which pays once per play. A permanent off-deck income stream from a single card will always beat a deck engine that has to be redrawn. The 1.5–2x result is structural, not a numbers problem.
- **Building is off-card.** Tiers, Cities, forts, rails and storage (§6 Building) cost Works and resolve at Home with no card play. So the deck's job is to make Works, and the real decisions happen in a build menu.
- **War is off-card.** Army moves, formations (§9), fleet missions and peace talks are free orders. Muster and Double Time (1 Energy) are the only places war touches the hand. Generals, the most card-like objects in the game (3 offered, pick 1, veteran upgrade picks 1 of 2), aren't cards.
- **Estate cards are placeholders in data.** In `ESTATE_CARDS`, every nation's own estate is a clone of a generic estate. Great Houses gets the Nobility list, Masquerade the Chancery list, Rootbinders the Clergy list, and Crown lists Envoys twice. So "a nation's own estate has its own cards" (§17) isn't true yet.
- **Signature cards are leftovers from v2.** `SIGNATURE` holds 16 entries such as Veche Bell, Daimyo's Call, Bank of Vantaro and Kurultai. None belongs to the 18 bible nations, while §17 lists different starting cards (Marriage Alliance, Hire Sellswords, Grand Carnival). Some court cards still name dead resources and units (Melt the Bells grants Fuel and Steel; Uhlans, Jager, Cuirassiers).
- **The unique-mechanics proposal mostly sits off-deck.** Aurebor's prince Favour, Sirepis's 6 Favour tokens and Dyspek's cohort plan are tracks and tokens. Each is a missed chance to put the nation's identity in the hand.

## Top 7 suggestions (ranked)

1. **Make route income flow through region cards.** A route is attached to the region that opened it and pays only when that region is **Produced** (or Traded again). Commerce VP can stay. This caps trade by Energy and draw, makes a big port region a jackpot card, and turns "which region do I play?" into a real choice. It is the most direct fix for trade over-performance.
2. **Fix the deck maths.** Start with about 10 cards: split the capital region into a Capital card and a Hinterland card, plus 4 basics as **Keep** commons. Draw 5, with Energy 3 and 4. Make about half the court pool Keep (commons that cycle, Dominion-style) and leave rares, decrees and war measures spent. Then decks really grow, the skip table starts to matter, and bloat vs. thinning becomes a choice.
3. **Give issues teeth and a printed exit.** Every issue reads "**Unresolved at end of Plan:** [penalty]" and "**Resolve:** [cost]", for example Strike: −2 Works, resolve for 1 Energy + 2 Gold. Some issues are Unplayable and Ethereal-style (they return to the top of the deck), so the free dead slots stop absorbing them.
4. **Let region cards gain verbs as they develop.** At tier 2 or 3 a type prints a fifth option on its region card. Harbour: Voyage + Produce together. Garrison Town: Muster 2. Market Town: Produce, then sell 2 at market. University: Produce + draw 1. Cathedral: Produce + resolve an Issue. This is upgrading a champion: tiers change what the card *does*, not just how much it yields.
5. **Move intrigue and generals into Energy.** Intrigue costs 1 Energy plus its spies, which makes Energy the single tempo budget. Generals become Keep cards ("Lead": this army gets its specialty and +1 move this round), so the commander you drew shapes the campaign.
6. **Add synergy hooks and remove dead draw.** Write about 20 trigger cards keyed to region types and verbs: Rail Bonds ("your next Produce this round also yields from each railed territory"), Enclosure Act (law: "Pasture Produce +1 Grain per Farmland in region"), Merchant Factor ("after you Trade, draw 1 and it costs 0"). Turn draw into **Prepare** (Retain 1) or **Scry 3**, which matter under an Energy cap.
7. **Turn the Bazaar into a card shop with services.** Keep 3 cards, plus **Remove a card** (3 Gold, once per round), **Upgrade a card to +** (4 Gold; §5 promises upgrades but never defines them) and **Pardon an Issue** (4 Gold). Scale the skip payout to the offer, not the deck size. Then finish the data: own-estate card lists and Signatures from the bible for all 18 nations.

## One bold idea

**Two-faced estate cards.** Make estates live *in the deck*. Each of your 5 estates puts one double-sided **Estate card** into your deck at setup. At Support 4+ it shows its boon face: Great Houses gives "Muster a House Levy of 2 Line; +1 Favour"; Merchants gives "Trade, then sell 2 at +1 price." At Support 2–3 it shows a weaker neutral face. At 0–1 it **flips into that estate's Issue**: Great Houses becomes Feud ("an army can't move; resolve: 2 Gold or give a House its war"), Workers becomes Strike, Clergy becomes Heresy. Petitions and Ministers upgrade the card (+). Support stops being a hidden dial, issues stop being a separate deck, and the estate draft slot becomes "upgrade this card." Every hand then shows you, in cardboard, how your nation feels about you. For Aurebor this *is* the prince mechanic: each prince is an estate card whose face you keep turned up by keeping them happy, and civil war is the moment three of them are face-down in one hand.

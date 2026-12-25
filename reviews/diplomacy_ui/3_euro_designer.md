# Review 3: the Eurogame designer

## Verdict

Diplomacy has more rules than war. That is the wrong way round for a two-hour game played on a timer. Brass has one loan rule. Concordia's diplomat is a single card. Twilight Imperium 4 cut its own politics down to "anything you say is non-binding, except trades and promissory notes." This chapter does the opposite. It builds a contract engine, a reputation economy and a spy minigame, and each has its own numbers.

I counted the rules, special cases and tracks in the Diplomacy chapter. My tally is rough but honest:

| Area | Rules and special cases |
| --- | --- |
| Offer screen and treaties | about 17 |
| Renown, Grievances, Broken Seal, Pariah | about 22 |
| Peace and war score | about 17 |
| Intrigue | about 22 |
| **Total** | **about 78** |

The chapter also uses about a dozen currencies or tracks. These are Gold, four goods, land, Renown, Grievances, agents, Security, Surety, war score and old-kingdom relations. A player planning in two minutes cannot price twelve currencies against each other. They will ignore most of them, which means we pay the rules cost and get no play from it.

## What is over-built

**Surety, escrow and multi-round payments.** These are banking software. They exist to make promises safe. But safe promises kill the best part of diplomacy, which is trust. TI4 works because most promises are only words. Keep "binds at once" for what changes hands now. Cut everything that is held by the game across rounds. If you want to pay over three rounds, make a deal each round. Each round is then a fresh chance to betray, and that is the game.

**Four treaties.** Trade Pact, Non-Aggression Pact, Defensive Alliance and Embargo each have their own effect, card effect and prerequisite. The screenshot shows only three of them, and the code has none of them as records. That tells me the design has not settled. Merge them into one **Pact**. Embargo stays, but only as a law. It is a one-sided act, not an agreement.

**Public or secret treaties.** Secret treaties need Dossiers to reveal them and Broken Seals to expose them. That is two rules to support one. Make every enforced Pact public. Secret deals still happen, out loud, unenforced. The rule becomes: the screen is public, the talk is private.

**Renown.** It has a start value, a cap, eight earn and lose lines, a Pariah threshold, two scoring thresholds and a tiebreak role. Almost every line duplicates something already rewarded. Winning battles already pleases the Army. Closing Rifts already pleases the Clergy. Breaking your word already angers the Crown. Renown scores at most 2 points. It is a whole economy for a rounding error. Cut it.

**Broken Seal and Pariah.** Broken Seal is the best idea in the chapter. It obeys "the deck is the state": your perfidy clogs your own government. Make it the *only* cost of bad faith, and cut Pariah. A visible count of Broken Seals on each nation's banner does Pariah's job. Players will refuse oath-breakers on their own.

**Grievances.** Four sources plus a no-cause rule plus a lifetime Grievance. Trim to three sources: they attacked you, broke a Pact with you, or were caught spying on you. Cut border disputes as a source.

**Intrigue.** This is the worst screen. To spy you place an agent (one Energy, one round), up to three, anonymous, then run one of four operations, each with three outcomes, a Security sum of four terms and a hidden modifier. The panel shows pickers for things you cannot yet do. Hidden Security from Watch also contradicts "odds shown from public numbers." Either the odds are true or they are not.

**Peace.** War score is a good idea with too many hooks. Cut the embargo term, the dispute term, multi-round reparations and the exposed-agent restriction. Fold "at least two battles" into the war score cost.

## Should spying be one verb?

Yes. One card, one target, one odds number, and three choices on a single row of buttons.

Cut agents completely. Your **trade routes into a nation are your agents.** Merchants carried letters, gossip and bribes. That fits the setting better than an abstract agent token. It also ties intrigue to trade, so two systems clash instead of running side by side. That clash is the TI4 spirit the brief asks for.

Cut quiet failure. A spy either succeeds or is caught. Two outcomes read in a glance. Three outcomes need a sentence.

## Should offers be presets?

No presets. Use one line: "You give ___, you get ___, plus a Pact or not." Presets multiply cases. One free line with a Pact checkbox covers every case the presets would.

Ten steppers for five goods are the visual problem in the screenshot. Replace them with an "Add" chip on each side. Clicking it opens your stock or theirs. Most deals carry one or two items, so the panel should show one or two items.

## The panel during a two-minute Plan

A player looks at a rival for ten seconds. In that time the panel must answer four questions. Are we at peace? Do I have cause? What can I offer? Can I hurt them? Each should be one row. Incoming offers go on top with Accept and Refuse. A counter-offer is just editing the offer and sending it back.

## What keeps the interaction

Interaction comes from tension, not from bookkeeping. Three tensions stay. Unenforced promises create betrayal. Pacts with a real cost to break create commitment. Spies riding on trade routes mean every partner is also a threat. Deals still bind at once, so trading works. Nothing waits across rounds, so nobody tracks escrow.

## The simplified system

**Deals.** One offer per rival per Plan. Terms: Gold, goods and land on each side, plus an optional Pact. Everything changes hands at once when accepted. Anything else is a spoken promise, never enforced.

**Pact** (one treaty, always public, 6 rounds). While it holds: no attacks between you, shared sight, and routes between you pay +1 Gold at each end. Its card enters both decks: 1 Energy, gain 2 Gold. Keeping it to the end pleases your Crown.

**Breaking faith.** Attacking a Pact partner, or declaring war without cause, puts a **Broken Seal** Issue in your deck and gives the victim cause. Broken Seals show on your banner.

**Cause.** You have cause against a nation that attacked you, broke a Pact with you, or was caught spying on you.

**Embargo.** A law only: no routes with one named nation.

**Spying.** Spymaster card, 1 Energy. Pick a nation and one of three operations. **Read:** see their hand, ledger and offers sent. **Steal:** take 3 Gold. **Stir:** put a Disorder Issue in their deck. Odds: 30%, +15% per trade route of yours into them, −20% if they have the Watch law, max 85%. On failure the victim learns who and gains cause.

**Peace.** As now, minus the cut terms: cede occupied land, reparations paid at once, or Honours.

### Screen sketch

```
LORDS OF SIREPIS          Pact: 4 rounds left · Seals broken: 0 · Your routes in: 2
---------------------------------------------------------------------------
Incoming:  They give 3 Gold, want 2 Grain + Pact      [Accept] [Refuse] [Edit]
---------------------------------------------------------------------------
Deal:   You give [3 Gold] [+ Add]     You get [2 Fuel] [+ Add]
        [x] Sign a Pact (6 rounds)                          [Send offer]
---------------------------------------------------------------------------
Spy (Spymaster, 1 Energy)   60% success
        [Read]   [Steal 3 Gold]   [Stir unrest]
---------------------------------------------------------------------------
[Declare war]   You have no cause: you take a Broken Seal
```

### Cut, merged, kept

| Cut | Merged | Kept |
| --- | --- | --- |
| Surety | Trade Pact, NAP, Defensive Alliance into Pact | Binding deals, paid at once |
| Escrow and multi-round payments | Agents into trade routes | Treaties as cards |
| Embargo as treaty and peace term | Sabotage and Incite into Stir | Broken Seal |
| Secret treaties | Renown's penalties into Broken Seal | Cause for war |
| Renown and its tables | Steal-what picker into Gold only | Embargo law |
| Pariah | Security sum into one odds number | Watch law, now public |
| Sweep, agent caps, placement | | War score peace, trimmed |
| Quiet failure, hidden Security | | Spoken, unenforced promises |
| Border dispute as a cause | | |

By my count this leaves about 25 rules and five currencies: Gold, goods, land, cause and Broken Seals. That is a third of today's size. I expect the table talk to get louder, not quieter.

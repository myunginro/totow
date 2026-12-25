# Diplomacy simplification: balance analyst

**Verdict:** cut most of it. The complexity does not buy the safety it appears to buy. Several exploits are still open in v4, and some of the machinery creates new ones.

Method: rules are from v4 and the two screenshots. Nothing is simulated. The screenshot labels are not in either Godot copy I searched, so I did not check behaviour in code.

## What is broken now

- **Renown farm.** Keeping a treaty to term earns +1, and a Non-Aggression Pact can have any term. Chain one-round pacts to reach 9 Renown, worth 2 points.
- **One-strike Pariah.** You start at 3 Renown and Pariah begins at 2. One causeless war or one exposed agent makes you Pariah. The screenshot shows a 37% exposure chance.
- **Spent reputation.** At 0 Renown, further betrayal costs no Renown. In the countdown, Renown barely matters to anyone below 6.
- **Surety launders gifts.** A friend posts a territory as bond, then "betrays" you. The land moves without a war.
- **Land gifts only wait.** Land handed over outside war scores after 3 rounds. A wonder can still be given to a friend.
- **Swaps still score.** Two friends fight two token battles, then cede one territory each. Both gain 2 points and lose no Realm.

The last review proposed netting cessions per opponent. v4 did not adopt it.

## Clunk, rule by rule

| Piece | Call | What it guarded, and the replacement |
| --- | --- | --- |
| Surety | Cut | Priced betrayal. The Broken Seal does that. |
| Multi-round payments, escrow | Cut | Guarded against default. No instalments means no default. |
| Trade Pact, Non-Aggression Pact, Alliance | Merge into Pact | One thing to sign and one thing to break. |
| Embargo as treaty and peace term | Cut; keep the law card | Joint embargoes can be promised aloud. |
| Secret treaties | Cut | Public deals are the best check on kingmaking. |
| Renown, both tables, Pariah | Cut | Broken Seal replaces them, without the farms. |
| Grievances | Cut | They mainly switch the −2 Renown off. |
| War score table, Honours | Cut | Honours is a pure point transfer between players. |
| Agents, cap, Sweep, Watch | Cut | Hidden Security also makes the shown odds untrue. |
| Four operations, three outcomes | One verb, one number | Dossier and Steal already show identical odds. |

Losing Grievances means causeless war is free of penalty. I accept that. The −2 never stopped a willing pair, and dogpiling a leader is wanted. War Weariness, the Army and Merchant estates, and Last Bastion remain.

## The minimum rules that keep exploits closed

**Betrayal.** Breaking a Pact puts a Broken Seal in your deck. It cannot be resolved and costs 1 point. You may sign no new Pact for 3 rounds. This still bites in the last round, which Renown does not.

A large enough prize will still justify betrayal, such as a restored wonder. That is good drama, not a leak.

**Cheap exits.** A Pact has no term. Either side may give notice in Plan, and it ends after the next round. Leaving is free but visible.

**Gifting.** Land is never on the offer screen. Goods are one-off, at most 6 per side, one deal per pair per round. All deals are shown at Reveal. No goods deals once the countdown starts.

The cap does not stop kingmaking. It limits one friend to 6 goods a round, and everyone sees it.

**Staged wars.** Conquest scores 2 per territory taken from a nation, minus 2 per territory it took from you. The maximum is 4 per opponent. It scores only if that opponent lost 2 units in the war.

A willing friend can still give you 4 points by burning units and land. No rule fully stops that. The cap and the friend's lost Realm make it expensive.

**Stonewalling.** A loser must not be able to refuse peace forever. A territory you occupy for 2 Upkeeps running becomes yours. No consent or war score is needed. Last Bastion still applies.

**Pact farming.** Each nation may hold at most 2 Pacts. This also stops a whole table signing itself to sleep.

## Spies

Keep the Spymaster card and drop everything around it.

- **Spy:** 1 Energy and 2 Gold. Name a nation. The card shows one number, 60%.
- **Success:** take 4 from its largest stock, and see its ledger. Nobody learns who did it.
- **Failure:** you are named to everyone. You get nothing.

Spying must pay the spy. In a free-for-all, pure damage is a gift to every bystander. So Incite and Sabotage leave the base game. They can return as rare Dispatch cards using the same verb.

This also removes Incite's annexation, a second route for moving land. Chancery still likes a success and hates being named.

There is no defensive card. If spying proves too safe, lower 60% for targets with a named building. Do not add a hidden modifier.

## Offers in a 2-minute Plan

The current screen shows ten steppers, all at zero, before you have decided anything. Embargo is a toggle with no visible target.

A rival's panel should be one screen with no scrolling:

```
LORDS OF SIREPIS        Pacts 1/2    Broken Seals 0

[ Deal ]   Give [3] [Grain]   for [2] [Fuel]      [Send]
[ Pact ]   No attacks. Routes between you +1.     [Offer]
[ Spy  ]   60% take 4 goods. 1 Energy, 2 Gold.    [Order]

[ War ]    "Declare war", or "Break pact and attack: -1 point"
```

At war, Pact becomes Peace, with one choice: stop fighting, optionally with a payment either way. Land moves only by occupation, so peace needs no land picker.

Incoming offers sit in one tray with Accept and Refuse. They show as one line each. An accepted deal moves goods at once. An unaccepted offer reserves nothing and greys out if unaffordable.

War declarations flip at Reveal. You can take a partner's payment and attack in the same Plan. That is betrayal working as intended, and it costs the Seal.

## The whole system

1. **Deal:** goods for goods, or for nothing, capped and public.
2. **Pact:** one treaty card in both decks. Play it at 0 Energy for 2 Gold. Maximum 2.
3. **War and peace:** declare freely. Hold occupied land 2 Upkeeps to own it.
4. **Betrayal:** Broken Seal, −1 point, 3 rounds without new Pacts.
5. **Spy:** one card, one number, two outcomes.
6. **Embargo:** an ordinary law card.

Ties go to fewest Broken Seals, then most territories. Old kingdoms keep arrears and Patron, with the Renown reward removed. Closing a foreign Rift keeps its 1 point.

"Keep what you hold" changes the war economy, so it is the riskiest change. Attackers no longer need to win the argument, only to stay.

## Test before locking

- A scripted colluding pair should win no more than 1.25 times its fair share.
- A betray-when-profitable player should win about as often as a loyal one.
- Compare 2-Upkeep occupation with 3, counting nations reduced to Last Bastion.
- Spy should be worth a little more than Levy, and never double it.
- Time the panel: a deal should take under 10 seconds to send.

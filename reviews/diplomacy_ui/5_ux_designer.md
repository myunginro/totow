# Diplomacy and intrigue: a strategy UX review

## Verdict

Both screens are database forms. They show every possible input and none of the decision. The designer is right: they are clunky, and the rules underneath cause much of it.

A player has two minutes, a hand, armies, fleets and up to seven rivals. Diplomacy might get 20 seconds. Design for that.

This is a desk review of rulebook v4 and two screenshots. I did not playtest. The checked-out code does not contain these exact panels.

## The offer screen

- I count 29 controls, and the panel's only feedback is "The offer is empty".
- Twenty are steppers. Offering 4 Gold for 2 Materiel takes seven clicks.
- It shows nothing about them: no existing treaty, no incoming offer, no wants, no likely value.
- The largest, reddest button is "Declare war". The irreversible act is the easiest to find.
- "No treaty" is a button for doing nothing.
- "Embargo" sits beside pacts as though it were something between us two. It targets a third nation.
- No treaty says what it does.
- "Add land" buttons list places. Land should be picked on the map.

## The intrigue screen

- Four operations, two pickers, an agent counter and three percentages each. That can mean 12 numbers.
- The pickers come first, although only some operations use them.
- Run buttons are greyed because a prerequisite is missing. Show the prerequisite instead of the forms.
- Placing and running both need Spymaster. A first operation therefore takes two card plays.
- The shown odds are 26% success and 37% exposed. Getting caught is likelier than winning. Few players should press that.
- Watch adds hidden Security that the odds omit. So the precise-looking numbers can be false.

## Rules that force the clutter

| Rule | Call | Why |
| --- | --- | --- |
| Surety | Cut | A second penalty system with its own composer |
| Payments over rounds, escrow | Cut | Needs durations, a ledger and default rules |
| Trade Pact and Non-Aggression Pact | Merge into Pact | Both mean "we get along" |
| Embargo as treaty | Cut | The law already does it; promise the rest aloud |
| Defensive Alliance | Keep | It changes wars |
| Term lengths | Cut | Pacts last until ended |
| Broken Seal, Pariah | Cut | Renown and a Cause already punish betrayal |
| Share a Dossier, secret treaties | Cut | Little use for the screen space |
| Four operations | Two | Dossier becomes a free rider; Incite becomes a rare card |
| Agents and caps | Cut | Setup work before the fun |
| Watch and Sweep | Merge into Guard | One defence, one bluff |
| Three-outcome odds | One number | Success, or you are named |
| Steal-what picker | Cut | Take Gold |

## The simplified system

### Offers

1. An offer is "I give X for Y", with up to two items a side.
2. Items are goods, Gold, a territory, a captured merchant, or a border claim.
3. An offer may also carry one tie: Pact, Alliance or Peace.
4. You have one open offer per rival. A new one replaces it.
5. Offered goods are reserved, so nothing can be promised twice.
6. Accepting binds at once. Counter reopens the line, reversed and filled in.
7. New offers close at 0:30. The last 30 seconds are for answering.
8. Unanswered offers lapse.

Rule 7 matters most. Without it, offers arrive at 0:03 and feel like spam. Ready mode needs a matching short answer window.

### Ties

- **Pact:** no attacks, and routes between you pay +1. It grants one dividend card (2 Gold).
- **Alliance:** a Pact, plus shared sight and a call to arms card.
- Either side may end a tie with one round's notice, free.
- Attacking through a tie costs 3 Renown and gives the victim a Cause.

The tie is a standing seal on the map and panel. The card is only its bonus. You never ask whether a treaty in your discard still counts.

### Cause and Renown

Rename Grievance to **Cause**, since estate Issues already use "Grievance". You get one when a nation attacks you, betrays you, or is caught spying. War without one costs 2 Renown. Renown keeps one short loss list: betray 3, causeless war 2, caught 1. Gains stay as they are, minus kept treaties.

### Spying

Play **Spymaster** (1 Energy), pick a nation, then pick a job.

- **Rob:** take 3 Gold.
- **Wreck:** click one development.

The odds are one number: 60%, or 80% with your route into them. Success also shows their hand and ties. Failure names you: lose 1 Renown, and they gain a Cause.

**Guard** is a face-down card or Spymaster mode. It stops every job against you this round and names the spies. The button reads "60% unless guarded". That is honest, and it creates a simultaneous mind game.

### Peace

Peace is an offer with the Peace tie. Show war score as a budget: "You may demand 6". Unaffordable terms are greyed on the map. Cut any stance ladder. Keep forced annexation, Honours and Last Bastion.

## Screen sketch

The default view is one row per rival. It answers: who wants something, who is dangerous, who can I hurt?

```
NATIONS                                         1:12
-----------------------------------------------------
INBOX (1)
 Qolla: gives 4 Gold for your 2 Materiel
 [Accept]  [Counter]  [No]
-----------------------------------------------------
 Sirepis     peace        12 pts    [ you sent: ... ]
 Qolla       PACT          9 pts    [ offer in ]
 Vask        AT WAR       14 pts    [ you may demand 6 ]
 Adrora      peace, CAUSE  7 pts
```

Clicking a row opens it in place. The map highlights that nation.

```
LORDS OF SIREPIS      peace, no tie
Likes: trade routes   Has plenty: Fuel

Give  [4 Gold x]  [+]
For   [2 Fuel x]  [+]   [+ land on map]
Tie   ( Pact )  ( Alliance )
      Pact: no attacks, routes +1. Your Crown +1.
[ Send ]

Spy (1 Energy)  [Rob 3 Gold]  [Wreck...]  60% unless guarded
                If it fails: you are named, -1 Renown.

                                 War (hold to declare)
                                 No Cause: -2 Renown
```

## Interaction details

- Press **+** for a row of six icons. Click adds one; right-click removes one.
- Preview your estate effects before sending. This links diplomacy to your nation at no rules cost.
- Show only public facts under "Likes" and "Has plenty". Fog still applies.
- Incoming offers appear as a small map toast, never a blocking popup.
- A sealed player can still answer offers, but not change spending.
- At reveal, show one news strip: deals signed, betrayals, spies named.

## What stays, and why it is enough

Bargaining, land deals, alliances, betrayal, theft, sabotage, bluffing and peace all survive. The cuts mostly remove memory work.

The setting survives too. A named spy, a broken Alliance and a demanded province tell stories. Sureties and three-way odds tell accounts.

## Risks to test

- Free notice may make Pacts too easy to leave before an attack. The one-round warning is the counterplay.
- Without Surety, late-game betrayal may be cheap. Watch round 12 onward before adding anything.
- A 60% job every Spymaster draw may feel noisy. Tune the loot before adding conditions.
- Time a real eight-player Plan. Target under 10 seconds to answer and 20 to compose.

# Review brief: simplify diplomacy, offers, treaties and spies

## Background

Read `/home/claude/totow/context/docs/rulebook_v4.md`, focusing on Diplomacy: the offer screen, treaties, Renown and Grievances, peace, intrigue and old kingdoms. Also read Trade routes (Economy) and estates' likes and hates.

Then look at the two screenshots of the current in-game panel. The designer finds them clunky and complicated.
- `/home/claude/totow/reviews/diplomacy_ui/offer_screen.png` is a nation's panel. It has a "Declare war (−2 Renown, no cause)" button, then "Make an offer" with treaty toggles (No treaty, Trade Pact, Non-Aggression Pact, Embargo), then You give / You get steppers for five goods, Add land buttons, and Send offer and Start over buttons.
- `/home/claude/totow/reviews/diplomacy_ui/intrigue_screen.png` is the Intrigue section. It shows agents (0 of 3), "Place an agent (Spymaster)", a "Steal what" good picker and a "Choose territory" button for Sabotage and Incite. Each operation has its own odds line (success / quiet failure / exposed) and its own Run button, greyed out with "You need an agent there".

The implementation lives in `/home/claude/kleinstaaten/godot` (see `ui/game.gd` and `core/rules.gd`) if you want to check behaviour.

The prior politics review (`/home/claude/totow/reviews/politics/`) added much of this: Surety, escrow, Pariah, Broken Seal, Watch/Sweep, three-outcome odds and so on.

The game's goals:
- 2 hours, 4 to 8 players, simultaneous secret planning on a timer.
- A digital game.
- In the spirit of Twilight Imperium: each mechanic simple, with depth from clashing systems.

Standing rules:
- No leader brake.
- "The deck is the state".
- Energy is the card-play budget.

## Task

Find what is clunky and over-built in diplomacy, offers, treaties and spies, both rules and screens, and propose a much simpler system that keeps the interaction.

Questions to cover:
- Which rules could be cut or merged with little loss? Consider Surety, escrow, multi-round payments, Embargo as both law and treaty, Trade Pact, Non-Aggression Pact, Defensive Alliance, Broken Seal, Pariah, Watch, Sweep, the three-outcome odds, four operations, steal-what pickers, agent caps, Renown earn and lose tables, and Grievance sources.
- Should spying be one card or one verb, with a single odds number, instead of four operations?
- Should offers be simpler, for example a few preset deal types, or "ask for X, give Y" in one line?
- How should the panel read during a 2-minute simultaneous Plan?
- What keeps real interaction between players (betrayal, deals, pressure) while cutting bookkeeping?
- Does each piece fit the setting?

## What to write

Write a critical, honest, non-sycophantic review of 900 to 1,300 words from your lens. End with a concrete simplified system: rules plus a screen sketch, stating what is cut, what is merged and what stays.

Style: plain markdown, sentences under 25 words, no emoji.

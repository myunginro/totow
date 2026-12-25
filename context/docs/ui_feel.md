# How the interface should feel

The user's direction (Dec 24, 2026): cards you can pick up and move about as fluidly as in Balatro; every click answers visibly; placeholder sounds.

## What to borrow

| From | What |
| --- | --- |
| Balatro | A card has a place it belongs and a place it is drawn; the second chases the first on a spring. Dragging swings it by sideways speed; its shadow drops as it lifts; the others make room and can be put in any order; a touch gives a quick damped wobble of size and angle |
| Slay the Spire | A card too dear is marked before you try. Draws fly from the deck one after another, discards arc to the pile, the piles bump as they land |
| Marvel Snap, Hearthstone | The place that will take the card lights up while you hold it; a wrong one lets the card swing home |
| Total War, Civilization | Sober buttons: hover, press, release. A few big moments get weight: sealing the turn, declaring war, a battle |

These come from knowing the games; the searches found remakes of Balatro's cards ([80.lv](https://80.lv/articles/balatro-s-card-movements-shaders-recreated-in-unity), [tilt shader](https://godotshaders.com/shader/balatro-card-tilt/)) but no write-up by its maker.
On sound: feedback should tell what you did and what came of it, related actions share a sound, and size follows importance ([Audiokinetic](https://www.audiokinetic.com/en/approaching-ui-audio-ui-design-perspective-2)); a strategy game leaves room to think ([Fast Company](https://www.fastcompany.com/3018071/what-software-makers-need-to-know-about-sound-effects)).

## Rules

- Paper, ink and wax, not neon: cards bend and slide, ink spreads, seals stamp. No glow, no screen shake but for a seal or a battle, and then 4 px.
- Answers start on the same frame. Hover 80-120 ms, press 60, cards 200-350, popups 160 in and 100 out. Nothing makes the player wait: input always works during motion, and a new action cuts the old motion short.
- Setting "Animation speed" (`anim_speed`) scales it all; "Reduced motion" turns springs, swings and shakes off.
- One place for motion (`ui/feel.gd`) and one for sound (`ui/sfx.gd`), so all buttons and cards behave alike and can be tuned together.
- Sounds are made by `tools/make_sounds.py`, so there are no rights to clear. They are placeholders: replace a file of the same name in `audio/`.

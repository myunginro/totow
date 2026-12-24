# Twilight of the Old World

A multiplayer strategy game: a roguelike deckbuilder crossed with a civ game. Free-for-all for 4 to 8 nations,
about two hours, simultaneous rounds. Built in **Godot 4.6** (GDScript).

The setting: the Sorcerous Empire of Aio fell long ago. Its successor states are declining, the Veil that carried
magic is thinning and finite, and a new world of steel, rail and mathematics is taking over. Eighteen human
nations compete through it (see `context/world_bible_expanded.pdf`).

## What's here

| Folder | What it holds |
| --- | --- |
| `godot/` | The game. `data/content.json` is the source of truth for rules values and content. |
| `context/` | Everything needed to pick the work up: design history, rulebooks, the world bible, reference art. Start with `context/CONTEXT.md`. |
| `context/docs/` | Rulebook v4 (current, written from the review synthesis; not yet in code), v3 and v2, the v2.0 holistic redesign, the unique nation mechanics proposal, the art prompt pack. |
| `context/reference/` | Reference sheets: field-manual design sheet, nation sheet, placeholder art sheets. |
| `screenshots/` | Renders from each stage of development, oldest first. |
| `design/` | Earlier UI and map mockups and the design-canvas sources. |
| `explorations/uiux/` | Generators and renders from the UI/map style exploration. |
| `archive/` | The frozen Python simulator the rules were first designed and balanced in. |

## Run the game

Open `godot/` in Godot 4.6 and press Play, or from `godot/`:

```sh
godot --path .                                                    # play
godot --headless --path . -s res://tests/test_core.gd             # tests
godot --headless --path . -s res://tools/batch.gd -- 6 6000 20 normal x '{}'   # 20 CPU games, 6 seats
```

More tools (screenshots, map renders, art generation) are listed in `context/CONTEXT.md`.

## Status (Dec 2026)

Playable against CPUs and hot-seat. Rules v3 are in: mini-hex map, simultaneous rounds, single deck with a
draft, fog of war, generals and formations, the finite Veil, Summits, alliances, the race to a points target.
Eighteen nations with lore, estates and unit rosters. Not built yet: each nation's unique mechanic
(proposed in `context/docs/unique_nation_mechanics_proposal.md`), real card art and 3D unit models, a balance pass.

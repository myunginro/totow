# Design reference

Chosen direction (Dec 2026): **Bad North-style minimal** — `mockups/4-Look09-LookBadNorth.jpg`.
Muted map, dark slate sea, small translucent cards, almost no chrome. Hand works like Slay the Spire
(hover to lift, click to pick up, targeting arrow, energy orb bottom-left, draw/discard piles, end turn).

Everything else is kept for reference:
- `mockups/1-HUD*`  first six interface themes
- `mockups/2-Map*`  six engine map styles (shader `style` 0–5; style 6 = euro cardboard + wood pieces)
- `mockups/3-Desk*` cartographer's desk layout in six looks
- `mockups/4-Look*` ten full looks with the card hand
- `source/`  the design-canvas artboards (.dc.html), generators (gen_sts.py, themes_sts.py) and map post-processing (mapfx.py)
- `maps/`    the map background renders

Live canvas: https://claude.ai/artifact/CXU9ocM2v8e1rmgy6mtp9t

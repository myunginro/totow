# Art pipeline

1. Generate a sheet with its prompt from the art prompt pack, and save it as `art/sheets/<sheet-id>.png`
   (the IDs and grids are in `sheets.json`, which is built from the prompt pack by `tools/make_art_manifest.py`).
2. Run the slicer from the `godot` folder (needs Python 3 with Pillow and numpy):

       python3 tools/slice_sheets.py                 # all sheets found
       python3 tools/slice_sheets.py settlements     # one sheet

3. Check `art/sprites/_preview/<sheet-id>.png`: every sprite with its number and name, on a checkerboard so you
   can see what was cut out. If a sprite is in the wrong slot, the sheet's order is off: regenerate or reorder it.
4. Start the game. Sprites are picked up by name (`core/art.gd`); anything without a sprite keeps its placeholder,
   so sheets can arrive one at a time.

What the slicer does: finds the grid even when cells are drawn a little off it, finds the background colour, cuts
the background out of map pieces, icons and UI (a flood fill from the cell edge, so parchment inside a figure
stays), trims and centres each sprite, skips empty cells, and writes `art/sprites/index.json`.

Already transparent PNGs are used as they are. Sheets with a busy background cut out badly: ask for the plain
#F0E6D2 background the prompts specify.

`python3 tools/slice_sheets.py --test` makes fake sheets in `art/test_sheets/` and slices them, to check the
pipeline. Delete `art/sprites/` afterwards (or slice your real sheets over it).

Used in the game so far: settlements (by tier, culture, capital, city-state, great power, colony), unit and ship
tokens on the map, terrain props (pine and oak clusters, mountain peaks) and card art in the hand. The rest of the
index is there for the panels as they are drawn.

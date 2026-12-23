# Archive: the Python simulator (frozen Dec 19, 2026)

Development is now **Godot-only** (`../godot`). This folder keeps the Python simulator that the game was
designed and balanced in (v0.2 to v0.10b) as a historical reference. It is no longer kept in sync.

- `python_sim/v10/` is the last ruleset (territories, terrain, CPU campaigns). Run it with
  `PYTHONHASHSEED=0 python3 -m v10.run <games> <seats> '<json>' <seed>` from `python_sim/`.
- `python_sim/export_from_python.py` used to write `godot/data/content.json`. It is retired:
  `content.json` is now the source of truth and is edited directly.
- Parity audit (Dec 19): differences found and fixed in Godot are listed in `../godot/docs/PARITY_AUDIT.md`.

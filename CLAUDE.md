# Twilight of the Old World

A simultaneous-turn grand strategy card game (4-8 players) in Godot/GDScript: each player leads a nation
through the end of an age, mixing deckbuilding (hand = land and court) with territory, armies, trade and
diplomacy. Everyone plans in secret, then the round resolves in fixed steps.

The Godot project is in `godot/`. Paths below are relative to it unless they start with `context/`.

## Docs
- `context/CONTEXT.md`: hand-over (setting, designer's decisions, code layout). `godot/README.md`: run commands (parts are stale).
- `context/docs/rulebook_v4.md`: current rules, the source of truth for play (edit it when a rule makes no sense, and say so).
- `context/docs/v4_build.md`: where each v4 rule lives in the code, shared state, events, and rulings where the rulebook is silent.
- `context/docs/roadmap.md`, `implementation_audit.md`: planned vs built.
- `context/docs/multiplayer.md`: the host-run network design and its stages. `ui_feel.md`: motion and sound.
- `context/docs/ui_review.md`: UI findings and style guide. `cpu_design.md`: CPU players.
- `context/docs/playtest_2026_12_26.md`: first playtest: findings and the design decisions that wait for the user (logs and scripts in `context/playtests/`).
- `context/V66_DESIGN.md`: the V6.6 design; `context/docs/v66_build.md`: its build contract (state, orders, parts, rulings); `context/docs/v66_playtest.md`: rules sheet and what to watch. Rules in `core/v66/`, data in `data/v66/`, screen in `ui/v66/`, map marks in `map3d/realm_marks.gd`.
- `context/docs/unique_nation_mechanics_proposal.md`: not built; awaits the user's picks.
- `data/content.json` and `data/v4/*.json`: all content and rule values (source of truth).
- **Pending work:** `roadmap.md` (open items by area) and `implementation_audit.md` (missing features, build order). Update them when work lands; don't keep a to-do list here.

## User rules (important)
- Never run CPU games, batch sims (`tools/batch.gd`) or `tests/test_core.gd` unless the user asks.
- Never commit or push unless asked.
- Code changes are delegated to subagents on smaller models (sonnet/haiku) with detailed briefs; the main session reviews.
- Keep screenshots to what's needed; prefer script output for verification.

## Running
- Godot 4.8: `/Applications/Godot.app/Contents/MacOS/Godot` (project started in 4.6; renderer `gl_compatibility`).
- Headless script: `cd godot && /Applications/Godot.app/Contents/MacOS/Godot --headless --path . -s <script.gd>`
- Screenshots need a window: drop `--headless`, add `--resolution 1600x900`, and save
  `root.get_texture().get_image()` after `RenderingServer.force_draw()`.
- A test script `extends SceneTree`. Load content first: `load("res://core/content.gd").load_all()`, then
  `var m = load("res://core/match.gd").create(6, 6000)` gives `m.rules` and `m.state`.
- Put throwaway scripts in the session scratchpad, not the repo.
- The user's machine is a MacBook Air M4: don't trust fps numbers.

## Architecture
- `core/rules.gd`: `Rules`, the big one: setup, plays, orders, `resolve_round`.
- `core/match.gd`: round flow, simultaneous planning on snapshots.
- `core/game_state.gd`, `core/player_state.gd`: the data.
- `core/snapshot.gd`: clones state for CPU planning (and saves).
- There is no declaration of war: every hostile act goes through `dip.hostile_act()`, every reputation change through `dip.reputation()`, every morale change through `morale.change()`.
- `core/plan_ahead.gd`: computers plan on worker threads from the deal on, each on its own clone; `Match.plan_ahead()` starts them again.
- `core/commands.gd`: UI/network/replay entry point, `Commands.apply()`.
- `core/net.gd`, `core/net/`: online play, run by the host (`server.gd`; `view.gd` = what a seat may know; `client.gd` is a `Match` for the screens). Hidden rolls use `s.secret_seed`, the map `s.world_seed`.
- What a territory gives: `s.land_out[tid]`, rolled by `terrain.gd assign_land()` (data `LAND` in core.json); `s.TTYPE[tid]` is only its special place. Pictures of land go through `Developments.look(s, tid)`.
- `core/v4/`: the rules by subject (war, march, navy, trade, estates, diplomacy, morale, titles, spies, wonders, veil, kingdoms, settle, people, supply, ...);
  `v4_build.md` has the list. Their numbers and texts are in `data/v4/*.json`.
- `core/terrain.gd`: terrain, rivers, passes, movement, roads and rails.
- `ai/brain.gd` (turns, offers), `ai/cpu.gd` (card and build values), `ai/plan.gd` (the round as a whole), `ai/shop.gd` (Dispatch, Markets), `ai/needs.gd` (worth of Grain, Fuel, people), `ai/field.gd` (armies, fleets), `data/v4/ai.json` (weights): CPU players.
- `map3d/map3d.gd`: 3D map, camera, fog, labels.
- `map3d/ink/`: the default map look (`Map3D.ink`, set before `setup()`; false = the old stepped tiles).
  `flow_terrain.gd` turns hexes into flowing ground, `ink_look.gd` holds the ink-and-watercolour materials and outlines.
  The look's settings (colour strength, pen, hatching, tiers) are the constants at the top of `ink_wash.gdshaderinc`. Only land with a ruler is painted; `UNRULED` is what the rest keeps.
  `cards.gd`: the scribbled trees (cards that turn to the eye) and the sketched edges of buildings.
- `map3d/plan_marks.gd`: the zoomed-out map (`Map3D.plan01()`, camera distance 17 to 25): crests, names, army and fleet flags; the ground shader's `plan` turns the country into washes and borders. `Map3D.set_bird()`: the view from straight above.
- `map3d/yield_marks.gd`: the layer of goods and troubles over each territory, from further off over each region (Y in the game; `game.gd _land_gives()` fills it).
- `map3d/round_play.gd`: acts out `state.playback` on the map after a round. `map3d/pieces/`: unit and ship models; `army_mass.gd`
  is an army on the map (a group of figures for each unit, or counters: setting `army_style`). Only the chosen army has a flag and the outline of `army_ring.gdshader`, which stays off whatever writes 7 in the stencil.
- `ui/v66/tutor.gd`: the V6.6 tutorial overlay (lit targets, arrow, bubble); lessons in `data/v66/tutorial.json`, see "Tutorial" in `context/docs/v66_build.md`.
- `map3d/traffic.gd`: goods on the move in V6.6 (arrowheads, trade lens only; the vehicles of `map3d/pieces/carriers.gd` are switched off).
- `map3d/minihex.gd`: MiniHex grid: territory per small hex, height levels, fog.
- `map3d/relief.gd`: smooth-elevation prototype, visual only.
- `map3d/tiles/`: modular tile parts (`terrain_tiles.gd`), road/river ribbons (`road_ribbons.gd`).
- `ui/game.gd`: main game screen.
- `ui/fm.gd`: palette, fonts, theme, frames. `ui/ink_box.gd`: hand-ruled ink frame; `ui/paint_box.gd`: painted frames, plates and slips stretched to size.
- `ui/bits.gd`: the shared icon pieces (counts, prices, act buttons, odds bars, marks): use them instead of sentences. Icons: `FM.icon(name)`, meanings in `context/docs/icon_audit.md`.
- `ui/tips.gd`: every tooltip (reads `tooltip_text`, short first line = title; an icon's meaning from `data/v4/icon_tips.json`). Godot's own are off.
- `ui/choices.gd`, `ui/choice_box.gd`: choices as rows of picture boxes, select then confirm. `ui/game_menu.gd`, `ui/settings_pages.gd`: the game menu.
- `tools/cut_sheets.gd`: cuts the painted sheets in `context/art_out` into `art/fm/` (icons, places, buildings, units, estates, generals, ui and card frames); then `--import` with mipmaps on.
- `ui/feel.gd`: how buttons, popups and numbers move; `ui/fm_hand.gd`: the card springs; `ui/sfx.gd`: sounds, made by `tools/make_sounds.py` into `audio/`.
- `ui/lobby.gd`, `ui/online_bar.gd`: the online table, and who has sealed; `ui/world_options.gd`: world settings, shared with `ui/setup.gd`.
- `ui/estates_bar.gd`: the estates across the top and their speech notes. `core/v4/foresight.gd` works out what an order would mean to them; their lines are in `data/v4/estate_lines.json`, looked up by `core/v4/estate_voice.gd`, slots kept in step by `tools/sync_estate_lines.gd`.
- `ui/alerts.gd`: what needs the player's attention each turn (`alert_slips.gd` draws it).
- `ui/card_shape.gd`: the picture window of each kind of card, on one common sheet (`fm_card.gd` draws them).
- The first click on the map takes a region (`light_region()`), the next one a territory inside it (`choose_territory()`); `game.gd _lit_region()`. The ground shader rules these lines.
- Planning marks (reach, cover, places on offer, waiting orders) are drawn by the ground itself, each small hex cut as the land is: `Map3D._mark()` -> `flow.mark()` (kinds in `MARK`). A highlighted territory is a white wash with a bold white border, never its small hexes. The floating tiles (`_tile`) are only for the old stepped look.
- `ui/card_tips.gd`: keyword boxes at a card's edge (`data/v4/keywords.json`); cards have no other tooltip. `ui/land_tip.gd`: the tip over a territory. `ui/works_gauge.gd`: Works.
- `ui/panels/muster_pop.gd`: the popup that raises units (a region card's Muster, or General Mobilisation's up to X).
- `ui/region_parts.gd`: a region as a whole, the lands held and the rest (greyed and locked), for its card and the side panel.
- `ui/panels/develop_pop.gd` (New plans, Fort, Rail; also what an empty building place opens), `plans_pop.gd` (the paid-for plans turned over, inside the choice overlay; folds to a tab to show the map), `act_view.gd` (side panel for cards that do a region action); `ui/pick_box.gd` the small territory and region boxes they share.
- `ui/panels/territory_pop.gd`: the territory popup of the side panel; `ui/army_tabs.gd`: army flags on its left edge. Name a territory with `Names.territory(s, tid)`.
- `ui/unit_card.gd`: unit, army and fleet cards. `ui/panels/`: the menu popups; `region.gd` (with `ui/region_map.gd`, the true shapes) and `supply.gd` (with `supply_map.gd`).
- `ui/relations_web.gd`: the Nations popup's web of crests and lines. `ui/panels/offer.gd`: the deal sheet. `ui/diplomat.gd`: the diplomat, his report slip and the reactions.
- `ui/icon_text.gd`: card texts drawn with icons; the texts in `data/` stay plain ("Pay 3 Gold: +4 Materiel.").
- `ui/names.gd`: display names for internal ids. Region ids ("P0 Capital") never change; players see `Names.place(id)`,
  and log lines go through `Names.prose()`.
- `ui/app.gd`: `App` autoload; the UI submits actions through `App.submit()`. `_open()` goes to a game: the match and `Map3D.prepare()` run on a thread behind `ui/loading.gd`, so neither may touch the scene tree or emit signals.

## Gotchas
- Simultaneous turns: CPU and human actions go through `Rules.order(p, kind, ...)`. While planning on a clone
  (`Snapshot.clone_rules`, `planning = true`), `order()` logs a reference-free entry; `resolve_round()` replays
  the entries on the real state with `replay()`, grouped by `step_of()`.
- A new action needs: a branch in `order()` that logs only ids/strings/plain values (never dicts of live state),
  a branch in `replay()` if it has args, a step in `step_of()` (default is 1), and a command in `core/commands.gd`.
- New `GameState` and `PlayerState` variables must also be put in a list in `core/net/view.gd`, or online players don't get them.
- New `GameState` fields must be added to `Snapshot.STATE_PROPS` (or `STATIC_PROPS` if they never change after
  setup), or clones/saves drop them. `PlayerState` script vars are copied automatically.
- Rules and AI code also run on worker threads: no nodes, no signals, and no `static var` or cache on shared objects (`mhex`, `Content` tables)
  that is filled while running; fill it in `MiniHex.warm()`. Whatever changes the real state while people plan must call `Match.plan_ahead()`.
- What a nation sees is kept in `war.sight(pid)` until its next order that can change it. `mhex` caches (`sites`, `quays`, `beside`, `links`) assume a fixed grid.
- Rule toggles use the pattern `q.get("flag", true)` on `rules.q`.
- Godot 4.8 is strict: `var x := expr` fails to parse when the type of `expr` is unknown (e.g. untyped method
  results). Use `var x: int = expr` or `var x = expr`.
- With `Map3D.ink`, hex borders are bent by `flow.warp()`: `mh.centre`, `mh.index_at()` and `mh.height_at()` follow the
  drawn ground, while `flow.raw_centre()` is the regular grid. Never mix the two.
- `Map3D` draws its viewport in real screen pixels, with interface units for the camera's screen points. Pen sizes in the ink
  shaders are in pixels of a 900-line picture.
- Ink shaders take sRGB vertex colours and work out all light in `light()`; use `InkLook.prop()` for new models.
- map3d's MiniHex (`mh`) and the rules' `state.mhex` are separate grids; their indices differ, their grid keys (`keys[i]`) match.
- An army stands on `a["hex"]` (a grid key) after a "march" order, else in the middle of `a["ter"]`; code that sets `a["ter"]` must erase `a["hex"]` and `a["cover"]`.
- `a["cover"]`: the hexes a player chose for an army (own hex first). Always read them through `MiniHex.footprint(a)`, which also gives the default width.
- `state.explored[pid]` is keyed by grid key, not by hex index.
- Fonts (`ui/fm/fonts`): IM Fell (SC / italic) for titles and headings; Source Serif 4 for body text. Don't use
  the flowery serif for small text.
- Unit art in `art/fm/units`: white backgrounds are cut to alpha with `tools/cut_alpha.gd`; the uncut originals
  are in git.

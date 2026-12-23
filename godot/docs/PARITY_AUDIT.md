# Parity audit: Godot vs the Python reference (Dec 19, 2026)

Before going Godot-only, the war-related code and every stat with a big gap were compared line by line with
`archive/python_sim/v10`. Method: 120 Python games vs 120 Godot games (classic CPU) at 4 seats, every shared stat
compared; gaps over about 35% were traced to code.

## Differences found and fixed in Godot
| What | Godot had | Reference | Effect |
|---|---|---|---|
| Secondary plans | every nation got 0–3 random secondary plans | off (`hybrid=False`) | **Main bug.** "war" as a secondary let builders, traders and explorers start wars from round 6: 2× the war-rounds, wars between peaceful plans that never happen in the reference |
| Expansions per turn | 2 (exporter merged the wrong way) | 3 | exporter fixed (now retired) |
| Cut-off colonies | blocked muster, ships, expeditions, envoys, investing, patronage | only Expand and Set Sail blocked | about 40% fewer expeditions and fewer wonders |
| Overseas links | per region, by its own coast | per connected colony cluster; land route avoids hostile armies | more inland colony regions cut off |
| Armies after a battle | rested army could not move either | rest stops attacks and raids only | slower armies, fewer claims and defensive moves |
| War occupation list | a holding taken twice counted twice | a set | inflated war score and War goals |
| Peace | no reparations; 4-round truce | reparations by stance gap (Debt Due if unpaid); truce from rules (3) | |
| Battle stance estimate | power ratio | hit-point ratio | |
| Attacker morale −1 after a repulse | Godot only | not in the reference | removed |
| Passive Chancery spies | not counted in stats | counted | stat only |

## Known remaining differences (left as is)
- The Brain personality layer (Godot only) plays war better than the classic CPU: about +0.3 to war's win rate.
- "Beasts" on settled wild land fire more often (whole-holding takes vs territory-by-territory), and armies run out of
  move points more often in the march loop. Small.
- Colony gold shortfalls (`cut_unpaid`) about 2× the reference; not yet traced.

## Balance after the fixes (Brain CPU, win rate vs fair share)
| Seats (games) | Build | Explore | Trade | War |
|---|---|---|---|---|
| 4 (400), parity fixes only | 0.56 | 0.60 | 1.10 | 1.75 |
| 6 (300), parity fixes only | 0.79 | 0.59 | 1.00 | 1.63 |
| 8 (300), parity fixes only | 0.82 | 0.88 | 0.75 | 1.56 |
| 4 (400), + war scoring changes | 0.68 | 0.75 | 1.35 | 1.23 |
| 6 (200), + war scoring changes | 0.82 | 0.77 | 1.22 | 1.20 |
| 8 (200), + war scoring changes | 0.75 | 0.73 | 0.98 | 1.53 |

War scoring changes, now the defaults in `content.json`: `held_cap` 4 (Conquests held cap 6 / 4 / 3 at 4 / 6 / 8 seats),
`goals_plus` 0 (War goals = holdings kept, not +1), `held_nations_only` (only land won from a rival nation earns
Conquests held; neutral kingdoms are pacified, not conquered). Win-rate noise at these sizes is about ±0.15.

Still open: war at 8 seats (1.5), explore and build below par everywhere, trade high at 4 and 6 seats.

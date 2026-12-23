import json, sys
tag = sys.argv[1]
a = json.load(open(f'v12_{tag}_0.json'))['results']; b = json.load(open(f'v12_{tag}_1.json'))['results']
def avg(x, y):
    if isinstance(x, dict): return {k: avg(x.get(k, 0), y.get(k, 0)) for k in set(x) | set(y)}
    if isinstance(x, (int, float)): return round((x + y) / 2, 3)
    return x
m = {k: avg(a[k], b[k]) for k in a}
m['civ_games'] = {k: a['civ_games'].get(k, 0) + b['civ_games'].get(k, 0) for k in set(a['civ_games']) | set(b['civ_games'])}
json.dump(m, open(f'v12_{tag}.json', 'w'), indent=1)
for k in ['turns_mean','turns_p10','turns_p90','close_games','midgame_leader_wins','win_by_focus','win_by_seat','works_share','military_share_by_focus','at_war_frac','disputes','full_wars','units_raised','battle_outcomes','deck','vp_sources']:
    print(k, m.get(k))
print('win_by_civ (expected 0.25):', dict(sorted(m['win_by_civ'].items(), key=lambda x: -x[1])))
print('games per civ:', m['civ_games'])

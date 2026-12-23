import json, sim3, sys
base = json.load(open('final5.json'))['params']
n = int(sys.argv[1]); tag = sys.argv[2]; extra = json.loads(sys.argv[3])
p = dict(base); p.update(extra)
d = sim3.summarize3(n, p, seed0=800000)
json.dump(dict(params=p, results=d), open(f'mod_{tag}.json', 'w'), indent=1)
keys = ['turns_mean','turns_p10','turns_p90','margin','close_games','midgame_leader_wins','win_by_focus','win_by_civ','win_by_seat','deck','deck_range','region_share','pvp_captures','take_conquest','revolts','calms','martial_law','unrest_conquest']
print(tag, {k: d.get(k) for k in keys})

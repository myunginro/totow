import json, sim3, sys
base = json.load(open('final5.json'))['params']
n = int(sys.argv[1]); mode = sys.argv[2]
p = dict(base); p['modifiers'] = mode == 'mod'
d = sim3.summarize3(n, p, seed0=800000)
json.dump(d, open(f'mod_{mode}.json', 'w'), indent=1)
keys = ['turns_mean','turns_p10','turns_p90','margin','close_games','midgame_leader_wins','win_by_focus','win_by_civ','win_by_seat','deck','deck_range','unrest_in_deck','region_share','regions_end','pvp_captures','take_conquest','colonies','colonies_revolted','famine',
        'unrest_applied','unrest_converted','unrest_colony','revolts','revolts_to_gp','calms','martial_law','strained_conquest','strained_spread','strained_cleared_by_play','vp_sources']
print(mode, {k: d.get(k) for k in keys})

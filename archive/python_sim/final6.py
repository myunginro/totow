import json, sim3
base = json.load(open('final5.json'))['params']
base.update(dict(modifiers=True, gen_vp_target=45, conquest_unrest=True, loyal_colonies=True, alden_calm=True, deck_target=34))
d = sim3.summarize3(1000, base, seed0=900000)
json.dump(dict(params=base, results=d), open('final6.json', 'w'), indent=1)
print({k: d.get(k) for k in ['turns_mean','turns_p10','turns_p90','margin','close_games','final_flip','midgame_leader_wins','win_by_focus','win_by_civ','win_by_seat','deck','deck_range','region_share','regions_end','pvp_wars','pvp_captures','take_conquest','colonies','colonies_revolted','fleets_disbanded','unrest_applied','unrest_conquest','unrest_colony','unrest_converted','revolts','revolts_to_gp','calms','martial_law','strained_conquest','strained_cleared_by_play','strained_spread','loyal_absorbed','vp_sources']})

import json, sys, sim7
n = int(sys.argv[1]); ov = json.loads(sys.argv[2]) if len(sys.argv) > 2 else {}
params = json.load(open('v7final_0.json'))['params']; params['alden_every'] = 3; params.update(ov)
r = sim7.summarize(n, params, seed0=int(sys.argv[3]) if len(sys.argv) > 3 else 5000)
for k in ['turns_mean','close_games','midgame_leader_wins','win_by_focus','works_share','military_share_by_focus','at_war_frac','disputes','full_wars','battles','pvp_battles','units_raised','battle_outcomes','deck','armies','generals','missions','council_used','gs_used','ch_used','commits','orders','shows','recalls','take_conquest','take_annex','gp_took_player']:
    print(k, r.get(k))

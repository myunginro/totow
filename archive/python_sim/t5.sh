#!/bin/bash
PYTHONHASHSEED=1 timeout 600 python3 sim3.py $1 "$2" | python3 -c "import json,sys; d=json.load(sys.stdin); print({k:d[k] for k in ['turns_mean','turns_p10','turns_p90','margin','close_games','final_flip','midgame_leader_wins','win_by_focus','win_by_civ','deck','deck_range','unrest_in_deck','region_share','famine','fleets_disbanded','colonies_revolted','districts','colonies']})"

"""Isolate the strategic triangle using intentionally extreme, mirrored policies.
No Rock-Paper-Scissors bonuses; the triangle must emerge from economy/combat.
"""
from adaptive import Config,run
from statistics import mean
import csv
from itertools import product

def experiments(seeds=64):
    for t,h,cluster in product((6,10,16),(12,18,24),(False,True)):
        for a,b in (("guard","rush"),("greed","guard"),("rush","greed")):
            margins=[]; wins=[]; battles=[]
            for seed in range(seeds):
                for ix in (0,1):
                    postures=(a,b) if ix==0 else (b,a)
                    x=run(Config(2,t,h,seed=seed,clustered=cluster,fixed_postures=postures))
                    d=x["nation_scores"][ix]-x["nation_scores"][1-ix]
                    margins.append(d);wins.append(1 if d>0 else .5 if d==0 else 0);battles.append(x["battles"])
            yield dict(territories=t,rounds=h,clustered=cluster,expected_winner=a,opponent=b,games=len(margins),
                       margin=round(mean(margins),4),win_pct=round(100*mean(wins),4),battles=round(mean(battles),4))
if __name__=="__main__":
    rows=list(experiments())
    with open("triangle_summary.csv","w",newline="") as f:
        w=csv.DictWriter(f,fieldnames=rows[0]);w.writeheader();w.writerows(rows)
    print(sum(x["games"] for x in rows),"mirrored games")

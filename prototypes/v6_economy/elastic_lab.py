"""Diagnostic triangle variants: common opening and capped defensive recruiting.
Extreme policies only. The controls are not proposed final unit/combat rules.
"""
from adaptive import Config,run
from statistics import mean
from itertools import product
import csv
def experiments(seeds=32):
    variants=(("common-opening",0,3),("cap-four",4,0),("cap-six",6,0),
              ("cap-four-opening",4,3),("cap-six-opening",6,3))
    for (name,cap,opening),t,cluster in product(variants,(6,10,16),(False,True)):
        for a,b in (("guard","rush"),("greed","guard"),("rush","greed")):
            margins=[];wins=[];battles=[]
            for seed in range(seeds):
                for ix in (0,1):
                    postures=(a,b) if ix==0 else (b,a)
                    x=run(Config(2,t,18,seed=seed+2000,clustered=cluster,fixed_postures=postures,
                        guard_concentration=1.5,guard_loss_multiplier=2.5,guard_failed_damage=0,capture_steps=2,guard_min_odds=.4,guard_protect=True,guard_recruit_cap=cap,fixed_opening=opening))
                    d=x["nation_scores"][ix]-x["nation_scores"][1-ix]
                    margins.append(d);wins.append(1 if d>0 else .5 if d==0 else 0);battles.append(x["battles"])
            yield dict(variant=name,recruit_cap=cap,opening=opening,territories=t,clustered=cluster,
                  expected_winner=a,opponent=b,games=len(wins),margin=round(mean(margins),4),win_pct=round(100*mean(wins),4),battles=round(mean(battles),4))
if __name__=="__main__":
    rows=list(experiments())
    with open("elastic_summary.csv","w",newline="") as f:
        w=csv.DictWriter(f,fieldnames=rows[0]);w.writeheader();w.writerows(rows)
    print(sum(x["games"] for x in rows),"mirrored games")

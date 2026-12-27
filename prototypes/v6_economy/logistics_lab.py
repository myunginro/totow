"""Diagnostic triangle variants: sustained offensive logistics rather than free recruitment.
Extreme policies only. The controls are not proposed final unit/combat rules.
"""
from adaptive import Config,run
from statistics import mean
from itertools import product
import csv
def experiments(seeds=32):
    variants=(("control",3.5),("light-logistics",5),("campaign-logistics",7),("heavy-logistics",9))
    for (name,budget),t,cluster in product(variants,(6,10,16),(False,True)):
        for a,b in (("guard","rush"),("greed","guard"),("rush","greed")):
            margins=[];wins=[];battles=[]
            for seed in range(seeds):
                for ix in (0,1):
                    postures=(a,b) if ix==0 else (b,a)
                    x=run(Config(2,t,18,seed=seed+3000,clustered=cluster,fixed_postures=postures,
                        guard_concentration=1.5,guard_loss_multiplier=2.5,guard_failed_damage=0,capture_steps=2,guard_min_odds=.4,guard_protect=True,guard_recruit_cap=4,fixed_opening=3,attack_budget=budget))
                    d=x["nation_scores"][ix]-x["nation_scores"][1-ix]
                    margins.append(d);wins.append(1 if d>0 else .5 if d==0 else 0);battles.append(x["battles"])
            yield dict(variant=name,attack_budget=budget,territories=t,clustered=cluster,
                  expected_winner=a,opponent=b,games=len(wins),margin=round(mean(margins),4),win_pct=round(100*mean(wins),4),battles=round(mean(battles),4))
if __name__=="__main__":
    rows=list(experiments())
    with open("logistics_summary.csv","w",newline="") as f:
        w=csv.DictWriter(f,fieldnames=rows[0]);w.writeheader();w.writerows(rows)
    print(sum(x["games"] for x in rows),"mirrored games")

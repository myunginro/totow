"""Diagnostic triangle variants: local defensive concentration and assault losses.
Extreme policies only. The controls are not proposed final unit/combat rules.
"""
from adaptive import Config,run
from statistics import mean
from itertools import product
import csv
def experiments(seeds=32):
    variants=(("baseline",0,1),("concentrate",1,1),("strong-position",1.75,1),
              ("costly-assault",0,2.5),("concentrate-attrition",1,2.5),
              ("strong-position-attrition",1.75,2.5),("deep-defense",2.5,3.5))
    for (name,concentration,loss),t,cluster in product(variants,(6,10,16),(False,True)):
        for a,b in (("guard","rush"),("greed","guard"),("rush","greed")):
            margins=[];wins=[];battles=[]
            for seed in range(seeds):
                for ix in (0,1):
                    postures=(a,b) if ix==0 else (b,a)
                    x=run(Config(2,t,18,seed=seed+2000,clustered=cluster,fixed_postures=postures,
                        guard_concentration=concentration,guard_loss_multiplier=loss))
                    d=x["nation_scores"][ix]-x["nation_scores"][1-ix]
                    margins.append(d);wins.append(1 if d>0 else .5 if d==0 else 0);battles.append(x["battles"])
            yield dict(variant=name,concentration=concentration,loss=loss,territories=t,clustered=cluster,
                  expected_winner=a,opponent=b,games=len(wins),margin=round(mean(margins),4),win_pct=round(100*mean(wins),4),battles=round(mean(battles),4))
if __name__=="__main__":
    rows=list(experiments())
    with open("defense_summary.csv","w",newline="") as f:
        w=csv.DictWriter(f,fieldnames=rows[0]);w.writeheader();w.writerows(rows)
    print(sum(x["games"] for x in rows),"mirrored games")

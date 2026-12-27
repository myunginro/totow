"""Inspect a reproducible nation's actual round-by-round hand and actions."""
from lab import *
import argparse
def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--mode",choices=MODES,default="flexconvert")
    p.add_argument("--scenario",choices=SCENARIOS,default="oil")
    p.add_argument("--seed",type=int,default=6000)
    p.add_argument("--seat",type=int,default=1)
    p.add_argument("--rounds",type=int,default=20)
    a=p.parse_args()
    c=Config(mode=a.mode,scenario=a.scenario,seed=a.seed,rounds=a.rounds,shortlist=2)
    x=run(c,trace=True)
    ts,ns=world(c)
    print("Territory ids by region, upper and lower row. Each id contains 9 mini-hexes.")
    for i in range(2):
        print(" ".join(f"{t.id:02d}({t.owner if t.owner>=0 else '-'})" for t in ts[i*len(ts)//2:(i+1)*len(ts)//2]))
    for r in x["trace"]:
        if r["nation"]!=a.seat:continue
        print(f'Round {r["round"]:2d}  standing {r["standing"]:5.1f}  production {r["capacity"]:5.1f}  army {r["army"]:4.1f}  land {r["owned"]}')
        print("  supply/need:",", ".join(f'{g} {r["supply"][g]}/{r["need"][g]}' for g in GOODS))
        print("  hand:",r["hand"],"institutions:",r["institutions"])
        for o in r["orders"]:
            print(f'  {o["action"]:<10} territory {o["territory"]} hex {o["hex"]}, cost {o["cost"]}, card {o["card"] or "—"}, discount {o["bonus"]}')
    print("Final standing:",round(x["focal_standing"],2) if a.seat==1 else "(focal metric refers to seat 1)")
if __name__=="__main__":main()

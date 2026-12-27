"""Same-seed paired oil disruption; compare the exposed nation, not global means."""
from lab import *
from dataclasses import replace
from itertools import product
def main():
    rows=[]
    for mode,s,n in product(("menu","strict","economic","hybrid","reserve","flex","charter","engine"),SCENARIOS,(2,4)):
        values=[]
        for seed in range(3000,3012):
            c=Config(mode=mode,scenario=s,actors=n,seed=seed,shortlist=2)
            x=run(c);b=run(replace(c,shock=False))
            values.append({k:x[k]-b[k] for k in ("focal_standing","focal_shock_cap","focal_recovery_cap","battles")})
        rows.append(dict(mode=mode,scenario=s,actors=n,seeds=len(values),**{k:round(mean(v[k] for v in values),5) for k in values[0]}))
    with open("shock_summary.csv","w",newline="") as f:
        w=csv.DictWriter(f,fieldnames=rows[0]);w.writeheader();w.writerows(rows)
    print("shock",sum(r["seeds"] for r in rows)*2,"games")
if __name__=="__main__":main()

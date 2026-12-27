"""Aggregate adaptive_* raw CSV files into compact reproducible trial results."""
import csv
import argparse
from pathlib import Path
from statistics import mean

def summarize(paths):
    for path in sorted(paths):
        with path.open() as f:rows=list(csv.DictReader(f))
        groups={}
        for x in rows:groups.setdefault((x["actors"],x["territories"],x["rounds"],x["model"]),[]).append(x)
        for key,g in sorted(groups.items(),key=lambda kv:(int(kv[0][0]),int(kv[0][1]),int(kv[0][2]),kv[0][3])):
            n,t,r,m=key
            avg=lambda k:mean(float(x[k]) for x in g)
            wars=[x for x in g if float(x["first_war"])>0]
            untouched=[x for x in g if int(x["untouched_count"])>0]
            first=mean(float(x["first_war"]) for x in wars) if wars else 0
            rec=dict(experiment=path.stem.removeprefix("adaptive_"),actors=int(n),territories=int(t),rounds=int(r),model=m,seeds=len(g),
             war_pct=100*len(wars)/len(g),first_battle_round=first,battles_per_actor=avg("battles")/int(n),
             repeat_battle_share=avg("repeat_battles")/max(avg("battles"),1),deals_per_actor=avg("trade_deals")/int(n),
             trade_volume_per_actor=avg("trade_volume")/int(n),idle_pct=100*avg("unused"),military_pct=100*avg("military_share"),
             shortage_pct=100*avg("shortage_share"),midleader_wins_pct=100*avg("leader_stays"),winner_attacks_pct=100*avg("winner_attacker"),
             avg_attacker_delta=avg("attacker_vp_delta"),avg_noninitiator_delta=avg("noninitiator_vp_delta"),
             untouched_per_game=avg("untouched_count"),games_with_untouched=len(untouched),
             avg_untouched_delta=mean(float(x["untouched_vp_delta"]) for x in untouched) if untouched else "",
             overall_vp_delta=avg("peace_total_vp_delta"),mean_capacity=avg("mean_capacity"),mean_vp=avg("mean_vp"),
             avg_unclaimed=avg("unclaimed"),avg_eliminated=avg("eliminated"))
            yield {k:round(v,4) if isinstance(v,float) else v for k,v in rec.items()}

if __name__=="__main__":
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--output",type=Path,default=Path("adaptive_summary.csv"))
    ap.add_argument("files",nargs="*",type=Path)
    args=ap.parse_args()
    records=list(summarize(args.files or [p for p in Path(".").glob("adaptive_*.csv") if p.name!="adaptive_summary.csv"]))
    if not records:ap.error("no raw CSV data")
    with args.output.open("w",newline="") as f:
        w=csv.DictWriter(f,fieldnames=records[0]);w.writeheader();w.writerows(records)
    print(f"{len(records)} grouped results written to {args.output}")

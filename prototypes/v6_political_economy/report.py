"""Compact committed summaries; regenerate raw detailed CSVs with sweep.py."""
import csv
from collections import defaultdict
from statistics import mean
from pathlib import Path

DYNAMIC=("core","economy","war","design","holdout","pacing","pacing-holdout","recipes")
SHOCK=("shock","shock-cluster","shock-targeted")
METRICS="score output final_output util food trade dependency partners congestion war battles captures sea_battles damage first_war idle procure treasury final_stock phenotypes investment_entropy recipe_types recipe_diversity recipe_share_standard recipe_share_heavy recipe_share_motor recipe_share_agro orders_extract orders_industry orders_link orders_warehouse orders_muster orders_guard orders_assault global_delta".split()
def read(file):return list(csv.DictReader(open(file)))
def avg(rows,k):
    vals=[float(x[k]) for x in rows if k in x and x[k]!=""]
    return round(mean(vals),5) if vals else ""
def cond(rows,k,condition):
    return avg([x for x in rows if float(x.get(condition,0))>0],k)
def write(file,rows):
    keys=list(dict.fromkeys(k for r in rows for k in r))
    with open(file,"w",newline="") as f:
        wr=csv.DictWriter(f,fieldnames=keys);wr.writeheader();wr.writerows(rows)

def compact_dynamic():
    out=[]
    for stage in DYNAMIC:
        path=Path(stage+"_raw.csv")
        if not path.exists():continue
        g=defaultdict(list)
        for r in read(path):g[r["label"],r["arch"],r["frontier"]].append(r)
        for (label,arch,frontier),rows in sorted(g.items()):
            d=dict(stage=stage,label=label,arch=arch,frontier=frontier,games=len(rows))
            d.update({k:avg(rows,k) for k in METRICS})
            d["first_war_conditional"]=cond(rows,"first_war","war")
            d["attacker_games"]=sum(float(x.get("attackers",0))>0 for x in rows)
            d["attacker_delta_conditional"]=cond(rows,"attacker_delta","attackers")
            d["attacker_positive_conditional"]=cond(rows,"attacker_positive","attackers")
            d["capture_games"]=sum(float(x.get("captures",0))>0 for x in rows)
            d["capturer_delta_conditional"]=cond(rows,"capturer_delta","capturer_count")
            d["winner_attacker_conditional"]=cond(rows,"winner_attacker","attackers")
            out.append(d)
    write("dynamic_compact.csv",out)

def compact_shock():
    out=[]
    for stage in SHOCK:
        g=defaultdict(list)
        for r in read(stage+"_raw.csv"):g[r["arch"],r["topology"],r["shock"]].append(r)
        for (arch,topo,shock),rows in sorted(g.items()):
            d=dict(stage=stage,arch=arch,topology=topo,shock=shock,games=len(rows))
            for k in rows[0]:
                if k.endswith("_delta") or k.endswith("_base"):d[k]=avg(rows,k)
            d["material_output_loss"]=round(mean(float(x["output_delta"])<-.1 for x in rows),5)
            d["max_output_loss"]=round(max(-float(x["output_delta"]) for x in rows),5)
            out.append(d)
    write("shock_compact.csv",out)
def compact_control():
    g=defaultdict(list)
    for r in read("controlled_raw.csv"):
        if 3<=int(r["round"])<=6:g[tuple(r[k] for k in ("arch","reserves","redundant","importer","shock","priority","mode"))].append(r)
    out=[]
    for key,v in sorted(g.items()):
        d=dict(zip(("arch","reserves","redundant","importer","shock","priority","mode"),key))
        d.update({k:avg(v,k) for k in ("power","baseline","delta","ready","ready_delta","stock","trade","food","output_other")});out.append(d)
    write("controlled_compact.csv",out)
    g=defaultdict(list)
    for r in read("mutual_trade_raw.csv"):
        if 3<=int(r["round"])<=6:g[r["arch"],r["alternative"],r["reserves"]].append(r)
    out=[]
    for key,v in sorted(g.items()):
        d=dict(zip(("arch","alternative","reserves"),key))
        d.update({k:avg(v,k) for k in v[0] if k not in d and k!="round"});out.append(d)
    write("mutual_trade_compact.csv",out)
    g=defaultdict(list)
    for r in read("posture_raw.csv"):g[r["mode"],r["frontier"],r["p"],r["q"]].append(r)
    out=[]
    for key,v in sorted(g.items()):
        d=dict(zip(("mode","frontier","p","q"),key));d["games"]=len(v)
        d.update({k:avg(v,k) for k in ("p_win","p_score","q_score","war","battles","captures")});out.append(d)
    write("posture_compact.csv",out)
if __name__=="__main__":compact_dynamic();compact_shock();compact_control()

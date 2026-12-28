"""Independent matched configuration sweep + mirrored postures. Standard library."""
from strategy import *
import argparse,itertools,concurrent.futures,csv
BASE=StrategyConfig()
VARIANTS={
 "baseline":{},
 "reserve":{"operations":"reserve"},
 "reserve-long":{"operations":"reserve","reserve_duration":6,"reserve_selective":True},
 "value":{"operations":"value"},
 "combined":{"operations":"combined","reserve_duration":5,"reserve_selective":True},
 "combined-raid":{"operations":"combined","reserve_duration":5,"reserve_selective":True,"raid":True},
 "combined-intel":{"operations":"combined","reserve_duration":5,"reserve_selective":True,"intel":True},
 "slow-repair":{"repair_rate":.22,"repair_under_pressure":.55},
 "hybrid":{"market_model":"hybrid"},
 "hybrid-firm35":{"market_model":"hybrid","firm_fraction":.35},
 "hybrid-firm90":{"market_model":"hybrid","firm_fraction":.90},
 "concessions":{"concessions":True},
 "specialize":{"specialization":True},
 "integrated":{"operations":"combined","reserve_duration":5,"reserve_selective":True,"raid":True,"repair_rate":.28,"repair_under_pressure":.7,"market_model":"hybrid","concessions":True,"intel":True},
 "integrated-no-war":{"operations":"combined","reserve_duration":5,"reserve_selective":True,"raid":True,"repair_rate":.28,"repair_under_pressure":.7,"market_model":"hybrid","concessions":True,"intel":True,"war":False},
}
METRICS="output food trade dependency score winner_gap war_game first_war battles captures raids raid_success responses reserve_orders peak_damage final_damage repaired delivery_rate promised delivered pacts ceasefires sanctions stock_purchased transit_volume spot_volume spot_transit broker_fees offices settled claim_actions contested_claim_turns claim_standoffs claim_deals resource_deals deal_contracts deal_delivery integration_stalls estate_completion neutral_left wealth order_industry order_fort order_entrench mobilized".split()
def write(p,rows):
    with open(p,"w",newline="") as f:
        dw=csv.DictWriter(f,list(rows[0]));dw.writeheader();dw.writerows(rows)
def jobs(stage,n,offset):
    if stage=="broad":
        for label,geo,f,top,s in itertools.product(VARIANTS,("strip","hex"),(False,True),("continental","island"),range(n)):
            yield label,"mixed",replace(BASE,geography=geo,frontier=f,topology=top,seed=offset+s,**VARIANTS[label])
    if stage=="posture":
        for label,geo,f,match,s,reverse in itertools.product(("baseline","reserve-long","value","combined","integrated"),("strip","hex"),(False,True),(("defender","aggressive"),("greed","defender"),("aggressive","greed")),range(n),(False,True)):
            yield label,"-vs-".join(match),replace(BASE,actors=2,geography=geo,frontier=f,topology="continental",posture=match[::-1] if reverse else match,seed=offset+s,**VARIANTS[label])
    if stage=="holdout":
        for label,nactor,geo,f,top,s in itertools.product(("baseline","combined","combined-raid","hybrid","integrated","integrated-no-war"),(3,5),("hex",),(False,True),("continental","island"),range(n)):
            yield label,"mixed",replace(BASE,actors=nactor,width=4,geography=geo,frontier=f,topology=top,seed=offset+s,**VARIANTS[label])
def one(t):
    label,match,c=t;x=run(c)
    x["variant"]=label;x["match"]=match
    if match!="mixed":
        i=c.posture.index(match.split("-vs-")[0]);x["pair_win"]=int(x["winner"]==i);x["margin"]=x["scores"][i]-x["scores"][1-i]
    else:x["pair_win"]=x["margin"]=0
    return x
def main():
    p=argparse.ArgumentParser();p.add_argument("stage",choices=("broad","posture","holdout"));p.add_argument("--seeds",type=int,default=5);p.add_argument("--offset",type=int,default=41000);p.add_argument("--workers",type=int,default=4);a=p.parse_args()
    ts=list(jobs(a.stage,a.seeds,a.offset));print(a.stage,len(ts),flush=True)
    with concurrent.futures.ProcessPoolExecutor(a.workers) as pool:rs=list(pool.map(one,ts,chunksize=4))
    write(a.stage+"_raw.csv",rs);group=defaultdict(list)
    for x in rs:group[x["variant"],x["geography"],x["frontier"],x["match"]].append(x)
    summary=[]
    for (v,g,f,m),xs in sorted(group.items()):
        summary.append(dict(variant=v,geography=g,frontier=f,match=m,games=len(xs),
                            **{k:round(mean(x[k] for x in xs),4) for k in METRICS+["pair_win","margin"]}))
    write(a.stage+"_summary.csv",summary);print("complete",len(rs),flush=True)
if __name__=="__main__":main()

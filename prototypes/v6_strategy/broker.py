"""Transit broker counterfactual: actual flows and fees, no standing for signing."""
from strategy import *
from sweep_strategy import write
def case(seed,permit,invest):
    c=StrategyConfig(actors=3,width=3,frontier=True,topology="continental",seed=seed,rounds=12,market_model="hybrid",pact=False,war=False,transit=permit)
    w=E.make_world(erules(c));s=Strategy(c,w);s.units=[];s.sync_forces()
    for t in w.sites:
        t.factories=0;t.recipes={};t.link=1;t.warehouse=0;t.stock=E.vec();t.extraction={p:1. for p in GOODS}
        t.geology["food"]=2.2;t.geology["ore"]=2.2;t.geology["oil"]=4. if t.owner==2 else .02
    w.sites[w.nations[0].capital].factories=3;w.sites[w.nations[0].capital].recipes={"standard":3}
    for n in w.nations:n.gold+=6
    if permit:s.transit[0,1]=12;s.transit[1,2]=12
    s.contracts=[Contract(0,2,0,"oil",1.5,1.,1,12)];s.next_contract=1
    def script(sys,i,e,r):
        if not invest or i!=1:return []
        return [Action(v,cost,cash,t,a,p) for v,cost,cash,a,t,p in E.candidates(w,w.nations[i],e,r) if t in ("industry","extract","link","warehouse")]
    s.script=script
    x=run(c,w=w,s=s,trace=True)
    return dict(seed=seed,permit=permit,invest=invest,broker_gold=w.nations[1].gold,broker_standing=x["scores"][1],buyer_standing=x["scores"][0],seller_standing=x["scores"][2],
                broker_fees_spot=x["broker_fees"],contract_transit=x["transit_volume"],spot_transit=x["spot_transit"],buyer_output=sum(h["powers"][0] for h in x["history"]),
                broker_output=sum(h["powers"][1] for h in x["history"]),seller_gold=w.nations[2].gold,broker_industry=w.nations[1].counts["industry"])
def main():
    rows=[]
    for invest in (False,True):
        for seed in range(56000,56024):
            a=case(seed,True,invest);b=case(seed,False,invest)
            for k in ("broker_gold","broker_standing","buyer_standing","seller_standing","buyer_output","broker_output","seller_gold","broker_industry"):a["delta_"+k]=a[k]-b[k]
            rows.append(a)
    write("broker_raw.csv",rows)
    out=[]
    for invest in (False,True):
        xs=[x for x in rows if x["invest"]==invest]
        out.append(dict(invest=invest,pairs=len(xs),**{k:round(mean(x[k] for x in xs),4) for k in ("broker_fees_spot","contract_transit","spot_transit","delta_broker_gold","delta_broker_standing","delta_buyer_standing","delta_seller_standing","delta_buyer_output","delta_broker_output","delta_seller_gold","delta_broker_industry")}))
    write("broker_summary.csv",out)
if __name__=="__main__":main()

"""Controlled campaign, trade-shock and negotiated claim fixtures.
All mechanisms abstract; no inference about real military operations.
"""
from strategy import *
from sweep_strategy import write

def campaign(seed,stance,operation,intervene,repair_rate=.45):
    c=StrategyConfig(actors=3,width=3,frontier=True,topology="continental",rounds=10,seed=seed,
        operations="reserve",reserve_duration=6,raid=True,market_model="hybrid",repair_rate=repair_rate,repair_under_pressure=.65)
    w=E.make_world(erules(c));s=Strategy(c,w)
    # Front source 5 borders both destinations 6,7. Defensive mobile reserves
    # at territory 8 can reach both within their legitimate movement range.
    a=5;targets=(6,7);b=targets[seed%2];target=w.sites[b];other=w.sites[targets[1-seed%2]]
    for t in w.sites:
        for p in GOODS:t.geology[p]=max(t.geology[p],2.6);t.extraction[p]=.8
    for t in (target,other):t.factories=2;t.recipes={"standard":2};t.link=2
    s.units=[];u=s.spawn(0,"mobile" if operation=="raid" else "line",a,2.4,1)
    v=s.spawn(1,"mobile",6 if stance=="static" else 8,2.4,1)
    s.spawn(2,"line",w.nations[2].capital,1.5,1);s.sync_forces()
    def script(sys,i,e,r):
        acts=[Action(v,cost,cash,t,site,p) for v,cost,cash,site,t,p in E.candidates(w,w.nations[i],e,r) if t in ("extract","industry","link","warehouse","repair","stabilize")]
        if repair_rate!=.45:acts=[replace(x,kind="rebuild") if x.kind=="repair" else x for x in acts]
        if i==1 and r==1 and stance=="reserve":acts.append(Action(30,1.25,.25,"reserve",v.site,unit=v.id))
        if i==1 and r==1 and stance=="static":acts.append(Action(30,1.8,.25,"entrench",v.site,unit=v.id))
        if i==0 and intervene and r<=4 and target.owner==1 and u.size>.2:
            task="raid" if operation=="raid" else "capture"
            if r==1 or u.objective<0:
                acts.append(Action(30,1.4 if operation=="raid" else 1.65,.25,"prepare",b,task,u.id))
            elif u.objective==b:
                acts.append(Action(30,1.65 if operation=="raid" else 2.475,.35 if operation=="raid" else .55,operation,b,unit=u.id))
        return acts
    s.script=script
    # For the controlled active campaign, disable automatic pact creation
    # that would prevent the scripted attack entirely, retain actual trade.
    s.c=replace(c,pact=False);c=s.c
    x=run(c,True,w,s)
    result=dict(seed=seed,stance=stance,operation=operation,intervene=intervene,repair_rate=repair_rate,capture=int(w.sites[b].owner==0),
        responses=x["responses"],battles=x["battles"],raids=x["raids"],peak=max([0]+[ev.get("success",0) for h in x["history"] for ev in h.get("events",[]) if ev["event"]=="raid"]),
        attacker=x["scores"][0],defender=x["scores"][1],neutral=x["scores"][2],relative=x["scores"][0]-max(x["scores"][1:]),economic_loss=sum(y["powers"][1] for y in x["history"]),
        neutral_power=sum(y["powers"][2] for y in x["history"]),aggregate_power=sum(sum(y["powers"]) for y in x["history"]),
        actual_damage=x["damage"]+x["raid_damage"],final_damage=w.sites[b].damage,trade=x["trade"])
    return result

def shock(seed,model,reserves,alternative,shock):
    c=StrategyConfig(actors=3,width=3,frontier=True,topology="continental",rounds=12,seed=seed,market_model=model,
        diplomacy="contracts",pact=False,war=False)
    w=E.make_world(erules(c));s=Strategy(c,w);s.units=[];s.sync_forces()
    for t in w.sites:
        t.factories=0;t.recipes={};t.extraction={p:1. for p in GOODS}
        t.geology["food"]=2.5;t.geology["ore"]=2.5;t.geology["oil"]=.03 if t.owner==1 else 3.5 if t.owner==0 else (2.5 if alternative else .03)
        t.stock=E.vec();t.warehouse=0;t.link=1
    buyer=w.sites[w.nations[1].capital];buyer.factories=3;buyer.recipes={"standard":3};buyer.warehouse=2 if reserves else 0
    # Stockpile investment represents a pre-game purchase: actual money transferred.
    if reserves:buyer.stock["oil"]=3.;w.nations[1].gold-=3.;w.nations[0].gold+=3.
    for n in w.nations:n.gold+=30. # same fixture endowment across branches
    # Contract with nearby supplier; spot alternatives may compete for gaps.
    s.contracts=[Contract(0,0,1,"oil",3.,1.,1,12)];s.next_contract=1
    hist=[];s.script=lambda *args:[]
    for r in range(1,13):
        if shock and r==4:s.sanctions[0,1]=(0,6)
        s.tick(r);preview=E.economic(w,r,False,s);s.negotiate(r,preview)
        e=E.economic(w,r,True,s);s.last=e
        hist.append(dict(output=e["by"][1]["power"],food=e["by"][1]["food"],stock=sum(t.stock["oil"] for t in w.sites if t.owner==1),trade=e["trade"],scores=[d["score"] for d in e["by"]],wealth=[n.gold for n in w.nations]))
    return dict(seed=seed,model=model,reserves=reserves,alternative=alternative,shock=shock,hist=hist,
        supplier=s.trade_links[0,1],alternative_volume=s.trade_links[2,1],spot=s.stats["spot_volume"],delivery=s.stats["delivered"]/max(.1,s.stats["promised"]))

def claim_fixture(seed,concessions,conflict=True):
    c=StrategyConfig(actors=3,width=3,frontier=True,topology="continental",rounds=10,seed=seed,concessions=concessions,pact=False,market_model="hybrid",war=False)
    w=E.make_world(erules(c));s=Strategy(c,w);t=w.sites[6];t.owner=-1;t.geology["oil"]=5.;t.extraction["oil"]=.85;t.factories=0;t.recipes={};t.integration=0
    # 0's estate interest versus 1's need for energy.
    s.site_estate={0:{t.region},1:set() if conflict else {t.region},2:set()}
    for x in E.owner_sites(w,1):x.geology["oil"]=.02;x.stock["oil"]=0.;x.factories=1;x.recipes={"standard":1}
    for x in E.owner_sites(w,0):x.geology["oil"]=.3;x.stock["oil"]=0.
    for n in w.nations:n.gold+=8.
    s.claims[0,t.id]=Claim(0,t.id,5,1,1,1);s.claims[1,t.id]=Claim(1,t.id,7,1,1,1)
    def script(sys,i,e,r):
        # Both parties prefer the claim unless it has been traded away.
        if t.owner==-1 and i in (0,1) and sys.concession_notices.get((i,t.id),-1)<r:
            return [Action(20,2.9,.7,"charter",t.id,str(5 if i==0 else 7))]
        return []
    s.script=script
    x=run(c,True,w,s)
    return dict(seed=seed,concessions=concessions,conflict=conflict,owner=t.owner,deals=x["resource_deals"],deal_contracts=x["deal_contracts"],deal_delivery=x["deal_delivery"],
        standoffs=x["claim_standoffs"],buyer_score=x["scores"][0],loser_score=x["scores"][1],neutral_score=x["scores"][2],buyer_oil=x["output"],settled=x["settled"])

def main():
    rows=[]
    for stance in ("rear","static","reserve"):
        for op in ("attack","raid"):
            for repair in (.45,.22):
                for seed in range(47000,47032):
                    a=campaign(seed,stance,op,True,repair);b=campaign(seed,stance,op,False,repair)
                    for k in ("attacker","defender","neutral","relative","economic_loss","neutral_power","aggregate_power"):a["delta_"+k]=a[k]-b[k]
                    rows.append(a)
    write("campaign_raw.csv",rows);summary=[]
    for stance in ("rear","static","reserve"):
        for op in ("attack","raid"):
            for repair in (.45,.22):
                xs=[x for x in rows if (x["stance"],x["operation"],x["repair_rate"])==(stance,op,repair)]
                summary.append(dict(stance=stance,operation=op,repair_rate=repair,pairs=len(xs),**{k:round(mean(x[k] for x in xs),4) for k in ("capture","responses","battles","raids","actual_damage","final_damage","delta_attacker","delta_defender","delta_neutral","delta_relative","delta_economic_loss","delta_aggregate_power")},positive_relative=mean(x["delta_relative"]>0 for x in xs)))
    write("campaign_summary.csv",summary)
    sh=[]
    for model in ("contract","hybrid"):
        for reserves in (False,True):
            for alt in (False,True):
                for seed in range(48000,48016):
                    a=shock(seed,model,reserves,alt,True);b=shock(seed,model,reserves,alt,False);h=a.pop("hist");k=b["hist"]
                    a.update(shock_loss=sum(k[i]["output"]-h[i]["output"] for i in range(3,6)),total_loss=sum(k[i]["output"]-h[i]["output"] for i in range(3,12)),
                        max_loss=max(k[i]["output"]-h[i]["output"] for i in range(3,6)),stock_at_shock=h[2]["stock"],
                        supplier_wealth_delta=h[-1]["wealth"][0]-k[-1]["wealth"][0],buyer_wealth_delta=h[-1]["wealth"][1]-k[-1]["wealth"][1],alt_wealth_delta=h[-1]["wealth"][2]-k[-1]["wealth"][2],
                        buyer_standing_delta=h[-1]["scores"][1]-k[-1]["scores"][1],recovery=next((i-6 for i in range(6,12) if h[i]["output"]>=k[i]["output"]-.1),6))
                    sh.append(a)
    write("shock_raw.csv",sh);sumsh=[]
    for key in sorted({(x["model"],x["reserves"],x["alternative"]) for x in sh}):
        xs=[x for x in sh if (x["model"],x["reserves"],x["alternative"])==key]
        sumsh.append(dict(model=key[0],reserves=key[1],alternative=key[2],pairs=len(xs),**{k:round(mean(x[k] for x in xs),4) for k in ("shock_loss","total_loss","max_loss","stock_at_shock","supplier_wealth_delta","buyer_wealth_delta","alt_wealth_delta","buyer_standing_delta","recovery","alternative_volume","spot","delivery")}))
    write("shock_summary.csv",sumsh)
    cl=[claim_fixture(s,enabled,conflict) for s in range(49000,49024) for enabled in (False,True) for conflict in (False,True)]
    write("claim_raw.csv",cl);su=[]
    for enabled in (False,True):
        for conflict in (False,True):
            xs=[x for x in cl if x["concessions"]==enabled and x["conflict"]==conflict]
            su.append(dict(concessions=enabled,conflict=conflict,games=len(xs),**{k:round(mean(x[k] for x in xs),4) for k in ("deals","deal_contracts","deal_delivery","standoffs","buyer_score","loser_score","neutral_score","settled")}))
    write("claim_summary.csv",su)
if __name__=="__main__":main()

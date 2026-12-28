"""Matched strategic dilemmas on the actual integrated rules, not scripted
winner assumptions. All actions and shipments paid in the common engine."""
from experiments import *

def resource_case(job):
    seed,resource,access,role=job
    roles=(role,'fortress','industrial')
    c=config(seed,3,3,'continental',True,roles,end_mode='fixed',
             diplomacy='closed' if access=='closed' else 'contracts',
             foreign='none' if access=='closed' else 'offtake')
    w=make_hex_world(c)
    # Same geography and starting infrastructure, vary only domestic oil and legal exchange.
    for t in w.sites:
        t.geology['oil']=({'scarce':.06,'buffered':.06,'moderate':.45,'abundant':2.5}[resource]) if t.home==0 else 3.4
        t.geology['ore']=2.3;t.geology['food']=2.8
        if t.owner>=0:
            t.extraction={p:.72 for p in GOODS};t.stock=E.vec()
            t.factories=int(t.id==w.nations[t.owner].capital);t.recipes={'standard':t.factories} if t.factories else {}
    cap=w.sites[w.nations[0].capital];cap.factories=3;cap.recipes={'motor':3}
    # Same storage infrastructure in all cases; only buffered starts with a finite fuel stock.
    cap.warehouse=3
    if resource=='buffered':cap.stock['oil']=7.0
    h,s,cr=run_reference(c,w)
    targets=[(r,target) for r,i,acts in s.turn_plans for kind,target,item,unit in acts if i==0 and kind in ('prepare','attack','raid') and target>=0]
    actual=[z for z in s.events if z['event']=='battle' and z.get('actor')==0]
    end=h[-1];scores=end['scores']
    return dict(seed=seed,resource=resource,access=access,role=role,
        output=mean(z['powers'][0] for z in h),food=mean(z['food'] for z in h),
        imports=mean(z['imports'][0] for z in h),buyer_score=scores[0],relative=scores[0]-mean(scores[1:]),
        win=int(scores[0]>max(scores[1:])),buyer_orders=sum(s.planned_actor[0,k] for k in WAR),
        buyer_battles=len(actual),resource_goals=sum(g.actor==0 and g.kind=='access' for g in s.goals.values()),
        enemy_oil_sites=sum(t.owner==0 and t.home!=0 and t.geology['oil']>=3 for t in w.sites),
        industry=s.planned_actor[0,'industry'],extract=s.planned_actor[0,'extract'],
        research=s.planned_actor[0,'research-tech']+s.planned_actor[0,'license-tech'],rights=s.planned_actor[0,'foreign-right'],
        oil_target_orders=sum(w.sites[t].geology['oil']>=3 for _,t in targets),
        total_trade=mean(z['trade'] for z in h),will=end['will'][0])
def main():
    jobs=list(product(range(12),('scarce','buffered','moderate','abundant'),('open','closed'),('industrial','maneuver','commercial')))
    with ProcessPoolExecutor(max_workers=4) as pool:rows=list(pool.map(resource_case,jobs,chunksize=3))
    write('resource_raw.csv',rows);summarize(rows,['resource','access','role'],'resource_summary.csv')
    print('resource cases',len(rows),flush=True)
if __name__=='__main__':main()

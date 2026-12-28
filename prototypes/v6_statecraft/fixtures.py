"""Matched, controlled mechanisms alongside campaign runs. Abstract quantities."""
from focused import *
from types import SimpleNamespace
from random import Random

class Network:
    def __init__(self,edges):
        self.original={E.pair((a,0),(b,0)):c for a,b,c in edges if c>0}
        self.res=self.original.copy();self.adj=defaultdict(list)
        for a,b in self.res:self.adj[a].append(b);self.adj[b].append(a)
    path=E.Routing.path
    move=E.Routing.move

def flow(seed,project,access,bypass,shock,fee,mode):
    rng=Random(seed)
    c=StateConfig(actors=4,width=3,frontier=True,commerce=mode,access=access,fee=fee,market_model='contract' if mode=='contracts' else 'hybrid')
    w=E.make_world(erules(c));s=Statecraft(c,w)
    s.transit.update({E.pair(a,b):99 for a,b in ((0,1),(1,2),(2,3),(0,3))})
    s.rights.update({E.pair(a,b) for a,b in ((0,1),(0,2),(0,3))})
    if access=='rights':
        s.rights.discard((0,2));w.embargo.add((0,2)) # identical seller denial across modes
    s.contracts=[Contract(0,2,0,'oil',3,1.,1,12),Contract(1,3,0,'oil',1,1.2,1,12)] if mode!='regional' else []
    gold=[40.,10.,10.,10.];vol=0.;value=0.;before=0.
    # Equal project cost: either other productive investment pays actual
    # external revenue from a finite local customer budget, or trade capacity.
    gold[1]-=3.;bank=10.;fees_before=0.
    for r in range(1,13):
        capacity=3.0 if project=='route' else 1.2
        direct=2.8 if bypass else 0.
        cap=0. if shock and 5<=r<=8 else capacity
        net=Network([(2,1,cap),(1,0,cap),(3,0,1.1),(2,0,direct)])
        groups={(i,0):E.Group((i,0),[]) for i in range(4)}
        groups[0,0].demand['oil']=3.5+rng.uniform(-.3,.3)
        groups[2,0].supply['oil']=4.+rng.uniform(-.3,.3)
        groups[3,0].supply['oil']=1.5
        # Hybrid baseline uses inherited quote method; regional uses weighted access.
        s.market(w,r,groups,net,list(groups),gold,True)
        delivered=groups[0,0].got['oil'];vol+=delivered
        if r<5:before+=delivered
        if 5<=r<=8:value+=delivered
        if project=='industry':
            x=min(bank,.35);bank-=x;gold[1]+=x
        assert abs(sum(gold)+bank-77)<1e-6
    return dict(seed=seed,project=project,access=access,bypass=bypass,shock=shock,fee=fee,mode=mode,
      volume=vol,disruption_delivery=value,early_delivery=before,broker_gold=gold[1],
      buyer_gold=gold[0],broker_fees=s.stats['broker_fees'],contract_offers=0.)

def rights(seed,choice,scarcity,shock,host_demand,share):
    # Small two-party asset-rights accounting fixture. A financed new deposit
    # is not existing output; compare one equal capital outlay. A separate
    # outside supplier has a finite physical stock each checkpoint.
    rng=Random(seed);gold=[30.,20.,20.];gold[0]-=4.;construction=4.
    output=0.;host_use=0.;bought=0.;entitlements=0.;delivered_right=0.;unmet=0.;royalty=0.
    for r in range(1,13):
        need=3.;base=.5 if scarcity else 2.5
        domestic=base+(1.5 if choice=='domestic' and r>=3 else 0.)
        new=(4.+rng.uniform(-.4,.4)) if choice in ('offtake','owned','royalty') and r>=3 else 0.
        route=.5 if shock and 6<=r<=9 else 3.
        # Same production site for ownership alternatives, explicit host minimum.
        # Host's minimum is protected before allocatable surplus. Consent is
        # tested via expected retained 4*(1-share) vs alternative domestic need.
        if choice in ('offtake','owned'):
            q=min(new*share,max(0.,new-host_demand),route,max(0.,need-domestic),gold[0]/.25)
            gold[0]-=.25*q;gold[1]+=.25*q
            entitlements+=min(new*share,max(0.,new-host_demand));delivered_right+=q;route-=q
        else:q=0.
        retained=new-q;used=min(host_demand,retained);host_use+=used
        # Residual exports, then outside supply. No double sale and no stock creation.
        need=max(0.,need-domestic-q);price=1.1 if scarcity else .8
        sold=min(max(0.,retained-used),route,need,gold[0]/price)
        gold[0]-=sold*price;gold[1]+=sold*price;route-=sold;need-=sold
        rt=0.
        if choice in ('royalty','owned'):
            rt=min(gold[1],sold*price*share);gold[1]-=rt;gold[0]+=rt;royalty+=rt
        outside=min(.8 if scarcity else 3.,route,need,gold[0]/price)
        gold[0]-=outside*price;gold[2]+=outside*price
        bought+=sold+outside;unmet+=need-outside;output+=new
        assert q+used+sold<=new+EPS
        assert abs(sum(gold)+construction-70)<1e-6
    return dict(seed=seed,choice=choice,scarcity=scarcity,shock=shock,host_demand=host_demand,share=share,
       unmet=unmet,host_use=host_use,production=output,entitlements=entitlements,rights_delivered=delivered_right,
       bought=bought,investor_gold=gold[0],host_gold=gold[1],royalty=royalty)

def will_fixture(seed,model,scenario,strength):
    # Matched exogenous trajectories: expose whether fatigue accumulation
    # differentiates sustained attrition from brief shock, independently of AI.
    c=StateConfig(actors=2,width=3,frontier=True,will_model=model,will_strength=strength,war=False)
    w=E.make_world(erules(c));s=Statecraft(c,w)
    for r in range(1,17):
        short=(scenario=='shortage' and r<=8);fighting=(scenario in ('attrition','winning','shock') and r<= (2 if scenario=='shock' else 8))
        s.last_loss[0]=.55 if fighting and scenario!='winning' else .15 if fighting else 0.
        s.last_war[0]=1. if fighting else 0.;s.last_commit[0]=2. if fighting else 0.
        s.last_gain[0]=1. if fighting and scenario=='winning' and r%2==0 else 0.
        e=E.economic(w,r,False,s)
        e['by'][0]['food']=.5 if short else .98;e['by'][0]['power']=e['by'][0]['installed']*(.55 if short else .95)
        # Keep local welfare fixed for this diagnostic. All inputs are scripted.
        for t in E.owner_sites(w,0):t.will=.85
        if model!='none':s.apply_politics(e,r)
        else:s.history[0].append((.78,0,0,0,0,0))
    h=s.history[0]
    return dict(seed=seed,model=model,scenario=scenario,strength=strength,min_will=min(x[0] for x in h),
       midpoint=h[7][0],final=h[-1][0],below=sum(x[0]<.48 for x in h),strain8=h[7][1])

def main():
    f=[flow(*x) for x in product(range(8300,8306),('route','industry'),('open','rights'),(False,True),(False,True),(.12,.40),('contracts','hybrid','regional'))]
    write('flow_raw.csv',f);summary(f,['project','access','bypass','shock','fee','mode'],'flow_summary.csv')
    q=[rights(*x) for x in product(range(8400,8408),('domestic','offtake','owned','royalty'),(False,True),(False,True),(1.,3.),(.25,.75))]
    write('rights_raw.csv',q);summary(q,['choice','scarcity','shock','host_demand','share'],'rights_summary.csv')
    h=[will_fixture(*x) for x in product(range(8500,8504),('snapshot','accumulated','contextual'),('attrition','winning','shock','shortage'),(.5,1.,1.5))]
    write('will_raw.csv',h);summary(h,['model','scenario','strength'],'will_summary.csv')
    print(len(f),len(q),len(h),'isolated fixtures')
if __name__=='__main__':main()

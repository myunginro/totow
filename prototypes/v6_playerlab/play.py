"""Checkpoint-based agent test: genuine current options, no future trajectory.
One player selects national actions at specified rounds; default policy plays
other rounds, military operations, and all opponents. Choices are hard filters,
not mere preferences; ongoing payments and residual production remain automatic.
"""
from pathlib import Path
import sys,json,argparse
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'v6_vertical'))
from hybrid import Hybrid
from experiments import *
ROOT=Path(__file__).parent
MODE={'J':MODES['J_bundle'],'V':MODES['V_bundle'],'H':rules('V',bundles=True,relief=True,offer_hand=1)}
SCENARIO={'land':(34,4,4,'corridor',True,('industrial','fortress','maneuver','commercial'),'oil'),
          'sea':(35,4,3,'island',True,('commercial','industrial','fortress','maneuver'),'port'),
          'frontier':(36,3,3,'continental',False,('expansion','industrial','maneuver'),'none')}
CHECKPOINTS=(5,9,13)
def rnd(x):return round(x,2)
def nums(m):return {str(k):rnd(v) for k,v in m.items()}
def label(a,k,rd):
    return 'R&D '+CAT[k].name if rd else OFFERS[oi(k)].name if is_offer(k) else CAT[k].name if k>=0 else None
def identity(a,k,rd):return (a.kind,a.item,a.target,label(a,k,rd),a.unit)
def stable_id(a,k,rd):return '|'.join(str(x) for x in identity(a,k,rd))
class CaseGame(Hybrid):
    def __init__(self,c,w,ru,shock,choices,stop):
        super().__init__(c,w,ru,shock);self.choices=choices;self.stop=stop;self.snap={};self.realized=defaultdict(list);self.hist=[]
    def picked(self,i,r,a,k,rd):
        super().picked(i,r,a,k,rd)
        if i==0 and r in CHECKPOINTS and a.kind not in OPERATIONS:
            self.realized[r].append(stable_id(a,k,rd))
    def phase_metrics(self,i,e,r,raw,v,wallet,cash,reserved,eligible):
        super().phase_metrics(i,e,r,raw,v,wallet,cash,reserved,eligible)
        if i!=0 or r not in CHECKPOINTS:return
        ru=self.rule(i);opts={}
        for a,k,rd in v:
            if a.kind in OPERATIONS:continue
            credit,_=self.local_credit(i,a,e,reserved) if not rd else (0.,[])
            b=replace(a,cost=a.cost-credit);dur=self.duration(b,ru,rd,k);sec='naval' if a.kind=='shipyard' else sector(a,self)
            if rd or sec=='rd':sec='flex'
            if r+dur-1>=self.c.rounds and dur>1:continue
            first=b.cost/dur
            allowance=1.5 if dur==1 and not rd and k==-1 and a.kind!='shipyard' else 0.
            q=wallet.quote(sec,first,allowance)
            if q is None and ru.foundation and k==-1 and not rd and (a.kind in BUILD|CLAIMS or a.kind=='mobilize' and a.item in ('line','rifles','balanced','cavalry')):
                alt=wallet.quote('flex',first*1.1,allowance)
                if alt is not None:q=alt;first*=1.1;sec='flex'
            if q is None or a.cash+a.bid+2*q[1]>cash+EPS:continue
            z=dict(id=stable_id(a,k,rd),kind=a.kind,item=a.item,target=a.target,card=label(a,k,rd),unit=a.unit,
                   total=rnd(b.cost),first=rnd(first),cash=rnd(a.cash+a.bid+2*q[1]),sector=sec,turns=dur)
            if a.kind=='facility' and not rd:z['effect']=BY[facility_item(a.item)].detail
            opts[z['id']]=z
        # Compact but not heuristic-ranked: all individually affordable
        # national actions retained, grouped and sorted by type/site/card.
        d=e['by'][i]
        own=[dict(id=t.id,region=t.region,coast=t.coast,pop=rnd(t.population),factory=t.factories,pending=t.pending,link=t.link,warehouse=t.warehouse,fort=t.fort,damage=rnd(t.damage),will=rnd(t.will),integration=t.integration,geology=nums(t.geology),extract=nums(t.extraction),raw=nums(t.stock),equipment=nums(self.bins[t.id]),installed=sorted(self.installations[t.id]),neighbors=[(j,self.w.sites[j].owner,self.w.edges[E.pair(t.id,j)][0]) for j in self.w.adj[t.id]]) for t in self.w.sites if t.owner==i]
        self.snap[r]=dict(round=r,role=self.c.roles[i],slots=self.c.slots,cash=rnd(cash),capacity=nums(wallet.left),power=rnd(d['power']),score=rnd(d['score']),short=nums(d['short']),imports=nums(d['imports']),surplus=nums(d['surplus']),known=[CAT[k].name for k in sorted(self.known[i])],temporary=[CAT[k].name for k in sorted(self.temp[i])],contracts=[OFFERS[k].name for k in self.offer_hand[i]],sites=own,units=[dict(id=u.id,kind=u.kind,site=u.site,size=rnd(u.size),readiness=rnd(self.readiness(u,e,r))) for u in self.alive(i)],ongoing=[dict(kind=j.action.kind,item=j.action.item,target=j.action.target,paid=rnd(j.paid),total=rnd(j.total),ticks=j.ticks,duration=j.duration) for j in self.jobs[i]],options=sorted(opts.values(),key=lambda z:(z['kind'],z['target'],z['item'],str(z['card']),z['unit'])),previous_realized=dict(self.realized))
        if r in self.choices:
            ids=self.choices[r];assert len(ids)<=self.c.slots and len(ids)==len(set(ids))
            for z in ids:assert z in opts,(r,z)
            v[:]=[(a,k,rd) for a,k,rd in v if a.kind in OPERATIONS or stable_id(a,k,rd) in ids]
            self.manual[i,r]=[dict(kind=opts[z]['kind'],item=opts[z]['item'],target=opts[z]['target'],card=opts[z]['card']) for z in ids]
        if self.stop==r:raise StopIteration
def run(scenario,mode,choices,stop=None):
    seed,actors,width,topo,developed,roles,shock=SCENARIO[scenario]
    c=minimal_config(seed,actors,width,topo,developed,roles,fixed=True,rounds=26)
    s=CaseGame(c,make_hex_world(c),MODE[mode],shock,choices,stop)
    try:h,s,cr=run_reference(c,s.w,s)
    except StopIteration:return s.snap[stop]
    return dict(mode=mode,scenario=scenario,score=rnd(h[-1]['scores'][0]),rank=1+sum(x>h[-1]['scores'][0] for x in h[-1]['scores']),power=rnd(mean(x['powers'][0] for x in h)),readiness=rnd(mean(x['operational'][0] for x in h)),last_power=rnd(h[-1]['powers'][0]),final_will=rnd(h[-1]['will'][0]),sites=h[-1]['sites'][0],known=[CAT[k].name for k in sorted(s.known[0])],assets={str(t.id):sorted(s.installations[t.id]) for t in s.w.sites if t.owner==0 and s.installations[t.id]},realized=dict(s.realized),requested=choices,capacity_residual=max(max(0,x['paid']+x['direct']-x['gross']-x['procure']) for x in s.audit),stock_residual=max(abs(s.manufactured[p]-s.consumed[p]-s.discarded[p]-sum(b[p] for b in s.bins.values())) for p in PRODUCTS))
def cli():
    p=argparse.ArgumentParser();p.add_argument('scenario',choices=SCENARIO);p.add_argument('mode',choices=MODE);p.add_argument('round',choices=['5','9','13','finish']);p.add_argument('choices',type=Path);p.add_argument('--summary',action='store_true')
    a=p.parse_args();choices={int(k):v for k,v in json.loads(a.choices.read_text()).items()} if a.choices.exists() else {}
    if a.round!='finish':
        t=int(a.round);assert set(choices)=={r for r in CHECKPOINTS if r<t},'Supply only previous checkpoints'
        result=run(a.scenario,a.mode,choices,t)
        # summary is a readable compact view, full JSON can be saved instead
        if a.summary:
            opts=result.pop('options');print(json.dumps(result,indent=1));print('OPTIONS: id | total / first / cash / turns | sector | effect')
            for z in opts:print(z['id'],f"{z['total']}/{z['first']}/{z['cash']}/{z['turns']}",z['sector'],z.get('effect',''),sep=' | ')
            return
    else:
        assert not choices or set(choices)==set(CHECKPOINTS)
        result=run(a.scenario,a.mode,choices)
    print(json.dumps(result,indent=1))
if __name__=='__main__':cli()

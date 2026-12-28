"""Estate priorities vs resource acquisition on the conserved map/economy.
Only one sponsored charter; compare forced alternatives and a transparent
heuristic. Estate support accelerates incorporation, never grants flat VP."""
from campaign_lab import *

class EstateLab(Strategy):
    def __init__(self,c,w,wanted,endorse):
        super().__init__(c,w);self.wanted=wanted;self.endorse=endorse;self.used=False
    def tick(self,r):
        super().tick(r)
        t=self.w.sites[self.wanted]
        if self.endorse and not self.used and t.owner==0 and t.integration>0 and self.connected(0,t.id,r,True):
            # A named local constituency supports incorporation once.
            self.used=True;t.integration=max(0,t.integration-1);self.stats['endorsement']+=1

def case(seed,mode,endorse,oil,delay):
    c=StrategyConfig(actors=3,width=3,frontier=True,topology='continental',seed=seed,rounds=10,
                     pact=False,war=False,claim_mode='conditional',integration=delay,market_model='hybrid')
    w=E.make_world(erules(c));a,b=3,5
    # Make adjacent neutral targets within initial house territory, one completes
    # a region and one has superior oil; both retain actual population.
    for x in (a,b):w.sites[x].owner=-1;w.sites[x].factories=0;w.sites[x].link=0;w.sites[x].recipes={}
    w.sites[a].region=w.sites[2].region;w.sites[b].region=max(t.region for t in w.sites)+1
    for t in w.sites:
        if t.owner==0:t.geology['oil']=.15;t.extraction['oil']=.45
        t.geology['food']=2.3
    w.sites[a].geology['oil']=1.;w.sites[b].geology['oil']=oil
    for x in (a,b):
        w.sites[x].extraction['oil']=.75;w.sites[x].extraction['food']=.55
    s=EstateLab(c,w,a,endorse);s.units=[];s.sync_forces();s.negotiate=lambda *a:None;decision=[-1]
    s.site_estate[0]={w.sites[a].region}
    def script(sys,i,e,r):
        if i!=0:return []
        if r==1:
            opts=[x for x in s.settlement_options(i,e,r) if x.target in (a,b)]
            if len(opts)!=2:return []
            # Fixed transparent resource/estate preference, not an optimizer.
            if mode=='estate':pick=next(x for x in opts if x.target==a)
            elif mode=='oil':pick=next(x for x in opts if x.target==b)
            else:
                pick=max(opts,key=lambda x: .22*x.value+min(e['by'][i]['short']['oil'],3)*w.sites[x.target].geology['oil']*.25+(.65 if endorse and x.target==a else 0))
            decision[0]=pick.target
            return [replace(pick,value=20)]
        # Invest normally after the single decision; no second conquest.
        return [Action(v,cost,cash,k,t,p) for v,cost,cash,t,k,p in E.candidates(w,w.nations[i],e,r) if k in ('industry','extract','link','warehouse','stabilize')]
    s.script=script;x=run(c,w=w,s=s,trace=True)
    return dict(seed=seed,mode=mode,endorse=endorse,oil=oil,delay=delay,picked_estate=int(decision[0]==a),picked_oil=int(decision[0]==b),
        owned=int(w.sites[decision[0]].owner==0) if decision[0]>=0 else 0,endorsement=s.stats['endorsement'],
        standing=x['scores'][0],output=sum(h['powers'][0] for h in x['history']))
def main():
    rows=[case(*x) for x in product(range(69800,69808),('estate','oil','adaptive'),(False,True),(1.4,5.),(2,5))]
    write('estate_raw.csv',rows);out=[]
    for mode,end,oil,delay in product(('estate','oil','adaptive'),(False,True),(1.4,5.),(2,5)):
        xs=[x for x in rows if (x['mode'],x['endorse'],x['oil'],x['delay'])==(mode,end,oil,delay)]
        out.append(dict(mode=mode,endorse=end,oil=oil,delay=delay,games=len(xs),**{k:round(mean(x[k] for x in xs),4) for k in ('picked_estate','picked_oil','owned','endorsement','standing','output')}))
    write('estate_summary.csv',out);print(len(rows),'estate choice cases')
if __name__=='__main__':main()

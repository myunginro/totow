"""Script one opening choice in a real integrated campaign. Not observed human behavior."""
import nations as N
from nations import *
from play import label
from pathlib import Path
ROOT=Path(__file__).parent
class Decision(N.Nations):
    def __init__(self,c,w,ru,name,choice=None):
        super().__init__(c,w,ru,name,'physical')
        self.choice=choice;self.realized=[];self.progress=[]
    def phase_metrics(self,i,e,r,raw,v,wallet,cash,reserved,eligible):
        super().phase_metrics(i,e,r,raw,v,wallet,cash,reserved,eligible)
        if i!=0:return
        self.progress.append(dict(r=r,knowledge=sorted(self.known[i]),offers=sorted(self.temp[i]),pending=[dict(kind=j.action.kind,site=j.action.target,item=j.action.item,paid=j.paid,total=j.total) for j in self.jobs[i]],cash=cash,power=e['by'][i]['power'],short=e['by'][i]['short'].copy()))
        if r!=1:return
        if self.choice is None:raise StopIteration
        def match(a,k,rd):return a.kind==self.choice['kind'] and a.target==self.choice['site'] and a.item==self.choice['item'] and label(a,k,rd)==self.choice['design']
        selected=[(a,k,rd) for a,k,rd in v if match(a,k,rd)]
        assert len(selected)==1,(self.choice,len(selected))
        v[:]=[(a,k,rd) for a,k,rd in v if a.kind in OPERATIONS]+selected
        self.manual[i,r]=[dict(kind=self.choice['kind'],target=self.choice['site'],item=self.choice['item'],card=self.choice['design'])]
    def picked(self,i,r,a,k,rd):
        super().picked(i,r,a,k,rd)
        if i==0 and r==1 and a.kind not in OPERATIONS:self.realized.append(dict(kind=a.kind,site=a.target,item=a.item,design=label(a,k,rd),cost=a.cost,cash=a.cash+a.bid))

def execute(seed,asym,mode,choice=None):
    N.JOB=('decision',seed,'developed',mode,'',False,'physical','none',0,'balanced',22,False,seed%4,asym,'native')
    c=minimal_config(seed,4,4,'corridor',True,tuple(ROLES[(seed+i)%len(ROLES)] for i in range(4)),fixed=True,rounds=22,slots=1)
    s=Decision(c,make_hex_world(c),replace(N.F.MODES[mode],composition=True),'developed',choice)
    try:h,s,_=run_reference(c,s.w,s)
    except StopIteration:return s.opens[0]|{'deck':sorted(s.temp_deck[0]),'capital':s.w.nations[0].capital}
    assert len(s.realized)==1,(mode,choice,s.realized)
    cap=max(max(0,x['paid']+x['direct']-x['gross']-x['procure']) for x in s.audit)
    stock=max(abs(s.manufactured[p]-s.consumed[p]-s.discarded[p]-sum(b[p] for b in s.bins.values())) for p in PRODUCTS)
    assert max(cap,stock)<1e-6
    return dict(seed=seed,asym=asym,mode=mode,choice=choice,realized=s.realized,score=h[-1]['scores'][0],readiness=mean(x['operational'][0] for x in h),
         early_power=mean(x['powers'][0] for x in h[:6]),mid_power=mean(x['powers'][0] for x in h[6:14]),final_known=sorted(s.known[0]),
         history=[dict(r=x['round'],power=x['powers'][0],ready=x['operational'][0],score=x['scores'][0],sites=x['sites'][0]) for x in h],progress=s.progress,cap_error=cap,stock_error=stock)
def main():
    jobs=[];openings={}
    for seed,asym in ((402,'physical'),(473,'mild')):
        for m in ('G','V_plan','fresh3'):
            o=execute(seed,asym,m);openings[str((seed,m))]=o
            opts=o['options'];cap=o['capital']
            # Exact same site and paid orders where possible across architectures.
            def choose(pred):return next((x for x in opts if pred(x)),None)
            common=choose(lambda x:x['site']==cap and x['kind']=='industry' and x['item']=='heavy') or choose(lambda x:x['kind']=='industry' and x['item']=='heavy')
            research=choose(lambda x:x['research'] and x['design']==('R&D Precision tools' if seed==402 else 'R&D Bioprocess'))
            picks=[common,research]
            if m!='G':
                prefer='Bioprocess' if seed==402 or m=='V_plan' else 'Precision tools'
                spec=choose(lambda x:x['temporary'] and x['site']==cap and x['kind']=='industry' and x['design']==prefer) or choose(lambda x:x['temporary'] and x['kind']=='industry' and x['design']==prefer) or choose(lambda x:x['temporary'])
                picks.append(spec)
            assert all(picks)
            jobs.extend((seed,asym,m,p) for p in picks)
    with gzip.open(ROOT/'decision_openings.json.gz','wt') as f:json.dump(openings,f)
    with ProcessPoolExecutor(max_workers=6) as ex:
        # map helper for tuple
        results=list(ex.map(work,jobs))
    (ROOT/'decision_outcomes.json').write_text(json.dumps(results,indent=1))
    print('realized',len(results))
def work(j):return execute(*j)
if __name__=='__main__':main()

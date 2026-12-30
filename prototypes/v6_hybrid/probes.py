from hybrid_lab import *
import json
class Forced(HybridLab):
    def __init__(self,*a,fast=False,**kw):
        super().__init__(*a,**kw);self.fast=fast;self.target=None;self.probe=[]
    def phase_metrics(self,i,e,r,raw,v,wallet,cash,reserved,eligible):
        super().phase_metrics(i,e,r,raw,v,wallet,cash,reserved,eligible)
        if i!=0:return
        if r==1:v[:]=[x for x in v if x[0].kind in OPERATIONS];return
        if r==2:
            opts=[(a,k,rd) for a,k,rd in v if isinstance(a,Sprint) and wallet.quote('flex',a.cost) is not None and a.cash<=cash]
            if not opts:return
            f,k,rd=sorted(opts,key=lambda x:x[1])[0];self.target=k
            choice=next((a,k,rd) for a,k,rd in v if rd and k==self.target and isinstance(a,Sprint)==self.fast)
            a,k,rd=choice;self.probe.append(dict(r=r,key=semantic(a,k,rd),cost=a.cost,cash=a.cash,duration=self.duration(a,self.rule(i),rd,k)))
            v[:]=[x for x in v if x[0].kind in OPERATIONS]+[(replace(a,value=1000),k,rd)]
        if r==3 and self.target is not None:
            opts=[(a,k,rd) for a,k,rd in v if not rd and k==self.target and wallet.quote(sector(a,self),a.cost/self.duration(a,self.rule(i),False,k)) is not None and a.cash<=cash]
            self.probe.append(dict(r=r,learned=self.target in self.known[i],physical_candidates=len(opts)))
            if opts:
                a,k,rd=opts[0];v[:]=[(replace(a,value=1000),k,rd)]+[x for x in v if x[0].kind in OPERATIONS]
class CapAware(HybridLab):
    """Sensitivity: physical bulk output still max .6, at .6 extraction
    cap-aware .4 instead of excluding; comparable ordinary scope priced
    normally; no same-effect tiny bulk project. No production edits."""
    def variants(self,i,raw,e,r,eligible):
        v=super().variants(i,raw,e,r,eligible);seen={(a.kind,a.item,a.target,k) for a,k,rd in v}
        ru=self.rule(i)
        for k in sorted(set(eligible)|self.temp[i]):
            cp=CAT[k]
            if cp.kind!='extract':continue
            for a in raw:
                if a.kind!='extract' or a.item!=cp.item:continue
                room=1-self.w.sites[a.target].extraction[a.item]
                if not .3+EPS<room<.6-EPS:continue
                if (a.kind,a.item,a.target,k) in seen:continue
                size=(room-.3)/.3
                b=replace(a,cost=a.cost*(1+.58*size),cash=a.cash*(1+.5*size),value=a.value*(1+.27*size))
                if k in self.temp[i] and k not in eligible:b=replace(b,cost=b.cost*ru.contract_fee,cash=b.cash*ru.contract_cash)
                v.append((b,k,False))
        return v
def main():
    rows=[]
    for fast in (False,True):
        s=build(544,'developed',['B','G','G','G'],0,'none',cls=Forced,fast=fast)
        h,s,_=run_reference(s.c,s.w,s);z=result(s,h);rows.append(dict(fast=fast,target=s.target,probe=s.probe,known=z['known'][0],score=z['scores'][0],power=z['power'][0],decisions=[x for x in z['decisions'] if x['i']==0 and x['r']<=4],rd_trace=[x for x in z['rd_trace'] if x[1]==0],cap=z['cap_error'],stock=z['stock_error']))
    assert rows[0]['target']==rows[1]['target'] is not None
    assert rows[0]['probe'][1]['learned']==False and rows[1]['probe'][1]['learned']==True
    scope=[]
    for cls in (HybridLab,CapAware):
        for seed,m in product((564,565,566),('A','B','C')):
            s=build(seed,'developed',[m,'G','G','G'],seed%4,'none',cls=cls)
            h,s,_=run_reference(s.c,s.w,s);z=result(s,h)
            scope.append(dict(scope=cls.__name__,seed=seed,mode=m,score=z['scores'][0],special=sum(x['special'] for x in z['decisions'] if x['i']==0),bulk_offers=sum(k in (8,9,10) for w in z['windows'] if w['i']==0 for k in w['offer']),initial_pool=next(w['pool'] for w in z['windows'] if w['i']==0),cap=z['cap_error'],stock=z['stock_error']))
    (ROOT/'probes.json').write_text(json.dumps(dict(sprint=rows,scope=scope),indent=1));print('Sprint',[(x['fast'],x['target'],x['probe']) for x in rows]);print('scope',scope)
if __name__=='__main__':main()

"""Audit old recipe retrofit gate, then expose one prior blocked proactive
commission at the actual V agent's R2 decision. Does not edit baseline."""
from case import *
import case as AC
Base=AC.Live
audit=[]
def missing(s,i,e,r,v):
    keys={(a.target,k) for a,k,rd in v if not rd and a.kind=='retrofit'}
    out=[]
    for k in sorted(s.known[i]|s.temp[i]):
        cp=CAT[k]
        if cp.kind!='industry':continue
        for t in E.owner_sites(s.w,i):
            if t.pending or not t.factories or t.id not in e['keys'] or not E.active(t):continue
            if not any(n>0 and p!=cp.item for p,n in s.retrofit_counts(i,t).items()):continue
            if (t.id,k) in keys:continue
            g=e['groups'][e['keys'][t.id]];old=max((p for p,n in s.retrofit_counts(i,t).items() if n>0 and p!=cp.item),key=lambda p:sum(E.recipes(s.w.rules)[p][q]*e['by'][i]['short'][q] for q in GOODS))
            old_rec=E.recipes(s.w.rules)[old];new=E.recipes(s.w.rules)[cp.item]
            diff=sum((old_rec[p]-new[p])*(min(2.5,e['by'][i]['short'][p])+.4*max(0,g.demand[p]-g.got[p])) for p in GOODS)
            out.append(dict(site=t.id,k=k,name=cp.name,old=old,new=cp.item,shortage_weighted_diff=round(diff,4),temp=k in s.temp[i]))
    return out
class GateAudit(Base):
    def phase_metrics(self,i,e,r,raw,v,wallet,cash,reserved,eligible):
        if i==0 and r in AC.ROUNDS:
            m=missing(self,i,e,r,v)
            audit.append(dict(case=self.case,mode=self.mode,round=r,missing=m))
        return super().phase_metrics(i,e,r,raw,v,wallet,cash,reserved,eligible)
class Proactive(Base):
    def variants(self,i,raw,e,r,eligible):
        v=super().variants(i,raw,e,r,eligible)
        if i!=0 or r!=2:return v
        # Only allow the exact site/design the agent desired as a proactive
        # retrofit on its existing capital plant. Ordinary price, contractor
        # multiplier, same physical operation, two-phase funding.
        for q in missing(self,i,e,r,v):
            if q['k']!=3 or q['site']!=self.w.nations[i].capital:continue
            a=Action(1.1+1.6*q['shortage_weighted_diff'],2.3,.65,'retrofit',q['site'],q['new'])
            if q['temp']:a=replace(a,cost=a.cost*self.rule(i).contract_fee,cash=a.cash*self.rule(i).contract_cash)
            v.append((a,q['k'],False))
        return v
def main():
    old=AC.ROUNDS
    try:
        AC.Live=GateAudit
        for p in sorted((ROOT/'runs').glob('*/outcome.json')):
            z=json.loads(p.read_text());a=AC.run(z['case'],z['mode'],z['answers']);assert a['score']==z['score']
        z=json.loads((ROOT/'runs/b_importer_V/outcome.json').read_text())
        a={k:v for k,v in z['answers'].items() if int(k.split('-')[0])<2}
        AC.ROUNDS=(1,2);AC.Live=Proactive
        req=AC.run('importer','V',a)['request']
        sel=next(x for x in req['menu'] if x['kind']=='retrofit' and x['k']==3 and x['site']==req['state']['capital'])
        print('new legal option',sel)
        new=AC.run('importer','V',a|{'2-order':z['answers']['2-order']|dict(order=sel['id'],why='counterfactual proactive retrofit')})
        AC.Live=Base;orig=AC.run('importer','V',a|{'2-order':z['answers']['2-order']})
        assert orig['status']==new['status']=='finished' and all(new['verified'].values())
        report=dict(audit=audit,proactive=dict(option=sel,original=dict(score=orig['score'],power=orig['power'],readiness=orig['readiness'],history=orig['history'],realized=orig['realized']),retrofit=dict(score=new['score'],power=new['power'],readiness=new['readiness'],history=new['history'],realized=new['realized'])))
        (ROOT/'proactive_probe.json').write_text(json.dumps(report,indent=1))
        for mode in AC.MODES:
            x=[q for q in audit if q['mode']==mode];print(mode,len(x),sum(bool(t['missing']) for t in x),sum(len(t['missing']) for t in x),sum(q['temp'] for t in x for q in t['missing']))
        print('original',orig['score'],orig['power'],'proactive',new['score'],new['power'])
    finally:AC.Live=Base;AC.ROUNDS=old
if __name__=='__main__':main()

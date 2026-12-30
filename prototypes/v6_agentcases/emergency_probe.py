"""Counterfactual one extra paid repair slot, actor0 on R9 only.
All pre-shock orders and opponent rules unchanged. Not new production rules."""
from case import *
import case as AC
BASE_LIVE=AC.Live
class ExtraRepair(BASE_LIVE):
    def _plan(self,i,e,r,raw):
        old=self.c
        if i==0 and r==9:self.c=replace(self.c,slots=2)
        try:return super()._plan(i,e,r,raw)
        finally:self.c=old
    def phase_metrics(self,i,e,r,raw,v,wallet,cash,reserved,eligible):
        allv=v[:]
        super().phase_metrics(i,e,r,raw,v,wallet,cash,reserved,eligible)
        if i==0 and r==9:
            chosen={a.target for a,k,rd in v if a.kind=='repair'}
            if not chosen:return
            options=[(a,k,rd) for a,k,rd in allv if a.kind=='repair' and a.target not in chosen]
            if not options:return
            a,k,rd=max(options,key=lambda z:(self.w.sites[z[0].target].damage*max(1,self.w.sites[z[0].target].factories),-z[0].target))
            v.append((a,k,rd));self.manual[i,r].append(dict(kind=a.kind,item=a.item,target=a.target,card=label(a,k,rd)))
def main():
    rows=[];old=AC.ROUNDS;AC.ROUNDS=tuple(x for x in old if x<=9)
    try:
        for folder in ('a_importer_G','b_importer_V','c_importer_C'):
            z=json.loads((ROOT/'runs'/folder/'outcome.json').read_text());ans={k:v for k,v in z['answers'].items() if int(k.split('-')[0])<=9}
            AC.Live=BASE_LIVE;a=AC.run(z['case'],z['mode'],ans)
            AC.Live=ExtraRepair;b=AC.run(z['case'],z['mode'],ans)
            assert a['status']==b['status']=='finished'
            assert a['history'][:9]==b['history'][:9]
            def pack(x):return dict(score=x['score'],power=x['power'],readiness=x['readiness'],r9=[d for d in x['realized'] if d['round']==9],history=x['history'],cap_error=x['cap_error'],stock_error=x['stock_error'])
            rows.append(dict(mode=z['mode'],normal=pack(a),extra=pack(b)))
    finally:AC.Live=BASE_LIVE;AC.ROUNDS=old
    (ROOT/'emergency_probe.json').write_text(json.dumps(rows,indent=1))
    for x in rows:print(x['mode'],x['normal']['score'],x['extra']['score'],'power',x['normal']['history'][9]['power'],x['extra']['history'][9]['power'],'r9 repairs',len(x['normal']['r9']),len(x['extra']['r9']))
if __name__=='__main__':main()

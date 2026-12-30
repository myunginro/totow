"""Replay actual decisions with extra diagnostics not exposed during play."""
from case import *
import case as AC
Base=AC.Live
ALL=[]
class Audit(Base):
    def phase_metrics(self,i,e,r,raw,v,wallet,cash,reserved,eligible):
        if i!=0 or r not in AC.ROUNDS or self.mode=='G':
            return super().phase_metrics(i,e,r,raw,v,wallet,cash,reserved,eligible)
        original=v[:];super().phase_metrics(i,e,r,raw,v,wallet,cash,reserved,eligible)
        req=self.requests[-1];menu={x['k'] for x in req['menu'] if x['temp']};ru=self.rule(i)
        for k in self.temp[i]-menu:
            opts=[(a,z,rd) for a,z,rd in original if z==k and not rd]
            causes=Counter()
            for a,z,rd in opts:
                locked=[j.action for j in self.before if not j.research]
                if any(self.key_action(a)==self.key_action(b) or (('industry' if a.kind=='retrofit' else a.kind,a.target)==('industry' if b.kind=='retrofit' else b.kind,b.target) and a.kind in BUILD|{'retrofit','administer','shipyard'}) for b in locked):
                    causes['prior project/site lock']+=1;continue
                d=self.duration(a,ru,False,k)
                if d>1 and r+d-1>=self.c.rounds:causes['time horizon']+=1;continue
                credit,_=self.local_credit(i,a,e,reserved)
                q=wallet.quote('naval' if a.kind=='shipyard' else sector(a,self),(a.cost-credit)/d)
                if q is None:causes['work/sector funds']+=1
                elif a.cash+a.bid>cash+EPS:causes['cash']+=1
                else:causes['unexpected menu filter']+=1
            ALL.append(dict(case=self.case,mode=self.mode,round=r,name=CAT[k].name,candidates=len(opts),causes=dict(causes),no_legal_candidate=not opts))
def main():
    try:
        AC.Live=Audit
        for p in sorted((ROOT/'runs').glob('*/outcome.json')):
            z=json.loads(p.read_text())
            if z['mode']!='G':
                a=AC.run(z['case'],z['mode'],z['answers']);assert a['score']==z['score']
    finally:AC.Live=Base
    (ROOT/'offer_diagnostics.json').write_text(json.dumps(ALL,indent=1))
    for x in ALL:print(x)
if __name__=='__main__':main()

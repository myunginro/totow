"""Forward commercial contracts compared against actual spot alternative.
Tests policy, not additional player-facing currency or score."""
from operations import *

class TradeLab(OperationLab):
    def __init__(self,*a,contract_policy='priority',**kw):
        self.contract_policy=contract_policy;self.marginal_rows=[];self.cash_preview=None
        self.actual_market=[];self.compact_depth=0
        super().__init__(*a,**kw)
    def market(self,w,r,gs,route,order,gold,apply):
        before=list(gold)
        z=super().market(w,r,gs,route,order,gold,apply)
        delta=[b-a for a,b in zip(before,gold)]
        if apply:self.actual_market.append((r,delta))
        else:self.cash_preview=delta
        return z
    def dry(self,r,t=None):
        oldcash=self.cash_preview;oldid=self.probe_id;oldresult=self.probe_result
        if t:
            x=Contract(self.next_contract,t.seller,t.buyer,t.good,t.qty,t.price,r,r+t.duration-1)
            self.contracts.append(x);self.probe_id=x.id;self.probe_result=None
        try:
            with self.economic_access():e=E.economic(self.w,r,False,self)
            return e,list(self.cash_preview),self.probe_result if t else None
        finally:
            if t:self.contracts.pop()
            self.cash_preview=oldcash;self.probe_id=oldid;self.probe_result=oldresult
    def bind_compact(self,*a,**kw):
        self.compact_depth+=1
        try:return super().bind_compact(*a,**kw)
        finally:self.compact_depth-=1
    def bind_firm(self,r,e,terms,consents):
        # Keep compact certification and physical binding exactly the same.
        if self.contract_policy=='priority' or self.compact_depth:
            return super().bind_firm(r,e,terms,consents)
        keep=[]
        candidates=[t for t in sorted(set(terms)) if t in consents.get(t.buyer,set()) and t in consents.get(t.seller,set())]
        # No invalid term can reach preview. Preserve inherited validation
        # on refused/unilateral terms by sending them through normal binder.
        invalid=[t for t in terms if t not in candidates];keep+=invalid
        if candidates:
            base,cash,_=self.dry(r)
            for t in candidates:
                if not (0<=t.seller<self.c.actors and 0<=t.buyer<self.c.actors and t.seller!=t.buyer and t.good in GOODS and 0<t.qty<=3 and .1<=t.price<=3 and 1<=t.duration<=6):
                    keep.append(t);continue
                if self.enemy_trade(t.seller,t.buyer,r) or any(x.seller==t.seller and x.buyer==t.buyer and x.good==t.good and not x.cancelled and x.end>=r for x in self.contracts):
                    keep.append(t);continue
                after,cash2,row=self.dry(r,t);a,b=t.seller,t.buyer
                def diff(i):
                    x,y=base['by'][i],after['by'][i]
                    return dict(power=y['power']-x['power'],food=y['food']-x['food'],ready=y['ready']-x['ready'],
                                shortage=x['short'][t.good]-y['short'][t.good],cash=cash2[i]-cash[i])
                buyer,seller=diff(b),diff(a)
                # Policy marginal utility, not scoring formula. Wealth matters
                # as actual future procurement capacity; price premium may be
                # accepted for insurance if there is a real named delivery.
                def utility(d):return 1.55*d['power']+1.2*d['food']+.4*d['ready']+.25*d['shortage']+.18*d['cash']
                # Strict: no worse than fallback spot for either party.
                # Insurance: buyer may pay slight premium for continuity,
                # seller must still prefer term to actual spot alternative.
                bu,su=utility(buyer),utility(seller)
                actual=row['actual'] if row else 0.
                accept=actual>=.5*t.qty-EPS and su>=-.015 and bu>=(-.10*actual if self.contract_policy=='insurance' else -.015)
                # Spot displacement and aggregate improvement separated.
                self.marginal_rows.append(dict(r=r,term=vars(t),actual=actual,buyer=buyer,seller=seller,
                  buyer_utility=bu,seller_utility=su,accepted=accept,third_party_cash=sum(cash2[i]-cash[i] for i in range(self.c.actors) if i not in (a,b))))
                if accept:keep.append(t)
        return super().bind_firm(r,e,keep,consents)

def one(j):
    seed,mp,m,p,metric=j;n=F.SCENARIOS[mp][0]
    s=build(seed,mp,['A']*n,seed%4,'none',rounds=26,cls=TradeLab,model=m,assurance='certified' if m=='A' else 'trial',
        roster=True,politics=True,firm=True,unified=True,compact=True,intent='baseline',
        maintenance='aggregate' if m=='A' else 'typed',foreign=m=='C',strict=True,return_terms=m=='C',
        operation='denial',standing=metric,contract_policy=p)
    s.c=replace(s.c,end_mode='crisis')
    R.FinalCrisis=Collective if m=='B' else Scheduled if m=='C' else BASE_CRISIS
    try:h,s,cr=R.run_reference(s.c,s.w,s)
    finally:R.FinalCrisis=BASE_CRISIS
    z=result(s,h)
    return dict(job=j,history=h,stats=dict(s.stats),scores=z['scores'],winner=winner(z['scores']),length=len(h),crisis=cr.start,
       marginal=s.marginal_rows,market=s.actual_market,contracts=[vars(x) for x in s.contracts],delivery=s.delivery_rows,
       rights=[vars(x) for x in s.licenses],denial=s.oprows,accounting=s.accounting,roster_error=s.roster_audit(),cap_error=z['cap_error'],stock_error=z['stock_error'])
if __name__=='__main__':
    js=[(seed,mp,m,p,'original') for seed,mp in ((701,'developed'),(702,'island_asym'),(703,'maritime'),(704,'eight')) for m in ('A','B','C') for p in ('priority','marginal','insurance')]
    with (Path(__file__).parent/'trade.jsonl').open('w') as f,ProcessPoolExecutor(max_workers=6) as pool:
        for n,x in enumerate(pool.map(one,js),1):
            f.write(json.dumps(x)+'\n');f.flush();print(n,len(js),x['job'],flush=True)

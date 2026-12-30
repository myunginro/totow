"""Paired deliberate policy changes from a shared prefix, actual legal
orders and negotiated delivery, not exogenous damage. Heuristic players.
"""
from candidates import *
class ChoiceCandidate(Candidate):
    def __init__(self,*a,intent='baseline',focus=0,heritage=False,**kw):
        super().__init__(*a,**kw)
        self.intent=intent;self.focus=focus;self.heritage=heritage;self.chosen_suffix=[]
        if heritage:
            # Same single inherited institution slot for each nation, distinct
            # domains by national material profile; no free new capacity or
            # work. Starting services use existing associated physical hub.
            for i,typ in enumerate(self.types):
                d=('logistics','civil','military','commercial')[typ]
                self.institutions[i,d]=(self.w.nations[i].capital,1)
                self.evidence[i,d]=2
    def raw(self,i,e,r):
        out=super().raw(i,e,r)
        if r<12 or i!=self.focus:return out
        changed=[]
        for a in out:
            if self.intent=='peace' and a.kind in ('prepare','attack','raid','blockade'):continue
            m=1.
            if self.intent=='limited':
                if a.kind in ('prepare','attack','raid','blockade'):m=1.8
                elif a.kind in ('mobilize','reinforce','deploy','scout'):m=1.20
                elif a.kind in ('industry','extract','warehouse','link'):m=.88
            elif self.intent=='commerce':
                if a.kind in ('office','warehouse','link','extract','repair','administer'):m=1.38
                elif a.kind in ('prepare','attack','raid','blockade'):m=.60
            elif self.intent=='peace':
                if a.kind in ('industry','repair','administer','extract','warehouse'):m=1.25
                elif a.kind in ('fort','reserve','entrench'):m=1.10
            changed.append(replace(a,value=a.value*m))
        return changed
    def firm_intents(self,r,e):
        terms,consents=super().firm_intents(r,e)
        if r>=12 and self.intent=='commerce':
            # Actor may deliberately accept a lawful commercial offer even
            # when a competitor benefits; no forced consent for counterpart.
            for t in terms:
                if t.seller==self.focus:consents[self.focus].add(t)
        return terms,consents
def one_choice(j):
    seed,mp,model,intent,heritage,focus=j;n=F.SCENARIOS[mp][0]
    s=build(seed,mp,['A']*n,seed%4,'none',rounds=26,cls=ChoiceCandidate,
            model=model,roster=True,politics=True,firm=True,unified=True,
            intent=intent,heritage=heritage,focus=focus)
    s.c=replace(s.c,end_mode='crisis')
    R.FinalCrisis=Collective if model=='B' else BASE_CRISIS
    try:h,s,cr=R.run_reference(s.c,s.w,s)
    finally:R.FinalCrisis=BASE_CRISIS
    z=result(s,h);post=[x for x in s.traces if x[0]>=12 and x[1]==focus]
    counts=Counter(a[0] for x in post for a in x[2])
    # Include specialist job starts; separate from military direct orders.
    return dict(job=j,types=s.types,roles=s.c.roles,scores=z['scores'],winner=winner(z['scores']),
      length=len(h),history=h,facts=s.facts,stats=dict(s.stats),focus_orders=dict(counts),
      focus_events=[x for x in s.events if x['r']>=12 and focus in (x.get('actor'),x.get('defender'),x.get('owner'))],
      contracts=[vars(x) for x in s.contracts],firm_log=s.firm_log,roster_error=s.roster_audit(),cap_error=z['cap_error'],stock_error=z['stock_error'])
if __name__=='__main__':
    js=[(seed,mp,m,intent,heritage,focus) for seed,mp,focus in ((631,'developed',0),(632,'island_asym',1),(633,'frontier',2)) for m in ('A','B') for heritage in (False,True) for intent in ('baseline','peace','limited','commerce')]
    p=Path(__file__).parent
    with (p/'choices.jsonl').open('w') as f,ProcessPoolExecutor(max_workers=6) as pool:
        for n,x in enumerate(pool.map(one_choice,js),1):
            f.write(json.dumps(x)+'\n');f.flush();print(n,len(js),x['job'],flush=True)

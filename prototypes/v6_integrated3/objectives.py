"""Targeted, bounded strategic alternatives from the same actual opening.
No invented resources, forced actions, bonus scores or perfect foresight.
"""
from reliability import *
class ObjectiveLab(Reliability):
    def __init__(self,*a,intent='baseline',checkpoint=10,**kw):
        super().__init__(*a,**kw)
        self.intent=intent;self.checkpoint=checkpoint;self.target=None;self.target_rows=[]
        self.aim_contracts=set();self.focus_options=[];self.aim_abort=False
    def select_case(self,e,r):
        # Pre-registered filter: EXISTING legal capture option for a nation
        # with at least .25 actual resource shortage and a relevant target.
        # Choose high material fit, with readiness and public estimated
        # resistance, not final winner or hidden plans. All branches same.
        cases=[]
        for i,d in enumerate(e['by']):
            for a in super().raw(i,e,r):
                if a.kind not in ('prepare','attack') or a.target<0 or (a.kind=='prepare' and a.item!='capture'):continue
                u=self.next_unit_by_id(a.unit);t=self.w.sites[a.target]
                if not u or t.owner in (-1,i) or u.domain!='land':continue
                for p in GOODS:
                    shortage=d['short'][p]
                    potential=t.geology[p]*t.extraction[p]*E.condition(t)
                    if shortage<.25 or potential<.25:continue
                    ready=self.readiness(u,e,r);defense=self.estimate_defense(t,e,r,i)
                    fit=min(2.,shortage)*min(2.,potential)*(.5+ready)/(1+.25*defense)
                    cases.append((fit,i,t.id,p,t.owner,u.id,shortage,potential,ready,defense))
        if not cases:return
        fit,i,j,p,op,unit,short,potential,ready,defense=max(cases)
        self.target=dict(i=i,j=j,p=p,op=op,unit=unit,r=r,fit=fit,short=short,potential=potential,ready=ready,defense=defense)
    def evaluate_standing(self,e,r):
        super().evaluate_standing(e,r)
        if r==self.checkpoint:self.select_case(e,r)
        if not self.target:return e
        g=self.target;i,j,p,op=(g[k] for k in ('i','j','p','op'));t=self.w.sites[j];d=e['by'][i]
        got=sum(x.delivered for x in self.contracts if x.buyer==i and x.seller==op and x.good==p and x.start>=g['r'])
        held=self.asset_cells[j][p] in self.footholds.get((i,j),set())
        owner=t.owner
        self.target_rows.append(dict(r=r,owner=owner,active=E.active(t),held=held,damage=t.damage,
             shortage=d['short'][p],imports=d['imports'][p],actual_aim_delivery=got,food=d['food'],power=d['power'],
             ready=d['ready'],will=self.will[i],margin=d['score']-max(x['score'] for k,x in enumerate(e['by']) if k!=i)))
        # All focus interventions use a bounded actual plan. Stop rather
        # than keep attacking a completed aim, or grind hopelessly.
        if r>self.checkpoint and (self.will[i]<.30 or (r>=self.checkpoint+5 and owner!=i and not held and self.failed[i,op]>=2)):
            self.aim_abort=True
        return e
    def raw(self,i,e,r):
        out=super().raw(i,e,r)
        if self.target is None or i!=self.target['i'] or r<self.checkpoint or self.intent=='baseline':return out
        g=self.target;j,p,op=g['j'],g['p'],g['op']
        resolved=self.w.sites[j].owner==i or self.aim_abort
        if self.intent=='pressure':
            # Access is the aim, not annexation; stop if real paid supplies
            # have already met a meaningful portion of original shortage.
            received=sum(x.delivered for x in self.contracts if x.buyer==i and x.seller==op and x.good==p and x.start>=g['r'])
            resolved|=received>=min(1.2,2*g['short'])
        war=self.intent in ('capture','pressure') and not resolved
        changed=[]
        for a in out:
            hostile=a.kind in ('prepare','attack','raid','blockade')
            if hostile and (not war or a.target!=j or a.kind in ('raid','blockade') or (a.kind=='prepare' and a.item!='capture')):continue
            v=a.value
            if war and hostile:
                v+=3.5 if a.kind=='attack' else 2.5 # finite policy valuation, not rule bonus
            elif war and a.kind in ('mobilize','reinforce','deploy') and a.target in self.w.adj[j]:
                v+=1.
            if a.kind=='extract' and a.item==p and not war:v+=1.1
            if a.kind in ('repair','administer') and a.target==j and self.w.sites[j].owner==i:v+=2.
            if self.intent=='bargain' and a.kind in ('link','warehouse','office'):v+=.5
            changed.append(replace(a,value=v))
        self.focus_options.append((r,len(changed),sum(a.kind in ('prepare','attack') for a in changed)))
        return changed
    def select_attack_cell(self,i,j,candidates,center,e,r):
        if self.target and i==self.target['i'] and j==self.target['j'] and self.intent=='pressure':
            p=self.target['p'];desired=self.asset_cells[j][p]
            if desired not in self.held(j):
                self.stats['goal_local_advances']+=1
                from formation import dist
                return min(candidates,key=lambda q:(dist(q,desired),dist(q,center),q))
        return super().select_attack_cell(i,j,candidates,center,e,r)
    def firm_intents(self,r,e):
        terms,consents=super().firm_intents(r,e)
        if self.intent not in ('bargain','pressure') or not self.target:return terms,consents
        g=self.target;i,op,p=g['i'],g['op'],g['p']
        if self.enemy_trade(i,op,r):return terms,consents
        if any(x.buyer==i and x.good==p and x.end>=r and not x.cancelled for x in self.contracts):return terms,consents
        need=e['by'][i]['short'][p]+e['by'][i]['imports'][p]
        reserve=sum(x.qty for x in self.contracts if x.seller==op and x.good==p and x.end>=r and not x.cancelled)
        available=sum(x.supply[p]+x.exported[p] for k,x in e['groups'].items() if k[0]==op)-reserve
        qty=min(.6,need,available)
        if qty<.2:return terms,consents
        term=FirmTerm(op,i,p,round(qty,5),1.2)
        # Buyer chooses specific offer; seller retains independent choice.
        terms={t for t in terms if t.buyer!=i};terms.add(term);consents[i].add(term)
        if 1.2*qty-.05*max(0,e['by'][i]['score']-e['by'][op]['score'])>.10:consents[op].add(term)
        return terms,consents
    def negotiate(self,r,e):
        # Offer actual specific-goal peace/access terms if already hostile.
        # This is an independently estimated acceptance, not forced consent.
        if self.target and self.intent in ('pressure','bargain'):
            g=self.target;i,op,p=g['i'],g['op'],g['p']
            if self.enemy_trade(i,op,r) and not self.pact_active(i,op,r):
                need=e['by'][i]['short'][p]
                supply=sum(x.supply[p]+x.exported[p] for k,x in e['groups'].items() if k[0]==op)
                qty=min(.6,need,supply)
                if qty>=.2:
                    t=Compact(op,i,p,round(qty,5),1.2)
                    # Defender weighs actual exhaustion/local denial and paid
                    # revenue against giving competitor resources. No new VP.
                    denied=self.asset_cells[g['j']][p] in self.footholds.get((i,g['j']),set())
                    payoff=.65*qty+1.1*(1-self.will[op])+.25*denied-.05*max(0,e['by'][i]['score']-e['by'][op]['score'])
                    self.bind_compact(r,e,t,{i:{t},op:{t} if payoff>.5 else set()})
        super().negotiate(r,e)

def one(j):
    seed,mp,m,intent=j;n=F.SCENARIOS[mp][0]
    s=build(seed,mp,['A']*n,seed%4,'none',rounds=26,cls=ObjectiveLab,model=m,assurance='trial',
            roster=True,politics=True,firm=True,unified=True,compact=True,intent=intent)
    s.c=replace(s.c,end_mode='crisis')
    R.FinalCrisis=Collective if m=='B' else Scheduled if m=='C' else BASE_CRISIS
    try:h,s,cr=R.run_reference(s.c,s.w,s)
    finally:R.FinalCrisis=BASE_CRISIS
    z=result(s,h);g=s.target
    orders=Counter(a[0] for x in s.traces if g and x[0]>=g['r'] and x[1]==g['i'] for a in x[2])
    events=[x for x in s.events if g and x['r']>=g['r'] and g['i'] in (x.get('actor'),x.get('owner'),x.get('defender'))]
    return dict(job=j,target=g,target_rows=s.target_rows,abort=s.aim_abort,orders=dict(orders),events=events,
          scores=z['scores'],winner=winner(z['scores']),length=len(h),history=h,stats=dict(s.stats),
          delivery=s.delivery_rows,compacts=s.compact_trace,roster_error=s.roster_audit(),cap_error=z['cap_error'],stock_error=z['stock_error'])
if __name__=='__main__':
    js=[(seed,mp,m,i) for seed,mp in ((661,'developed'),(662,'island_asym'),(663,'frontier'),(664,'maritime'),(665,'eight'),(666,'developed'))
        for m in ('A','B','C') for i in ('baseline','peace','bargain','capture','pressure')]
    p=Path(__file__).parent
    with (p/'objectives.jsonl').open('w') as f,ProcessPoolExecutor(max_workers=6) as pool:
      for n,x in enumerate(pool.map(one,js),1):
        f.write(json.dumps(x)+'\n');f.flush();print(n,len(js),x['job'],bool(x['target']),flush=True)

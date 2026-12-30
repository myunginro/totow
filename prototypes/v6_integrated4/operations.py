"""Explicit paid denial and recovery orders on the existing local-cell solver.
Research-only; no new resources or combat points."""
from pathlib import Path
import sys
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'v6_integrated3'))
from settlements import *
from formation import engage, footprint, neighbors, dist, profile

class OperationLab(SettlementLab):
    def __init__(self,*a,operation='denial',standing='original',**kw):
        self.operation=operation;self.standing=standing;self.denial={};self.oprows=[];self.tags={}
        self.accounting=[];self.payment_rows=[]
        super().__init__(*a,**kw)
    def wanted_good(self,i,j,e):
        t=self.w.sites[j];short=e['by'][i]['short']
        return max(GOODS,key=lambda p:min(short[p],t.geology[p]*t.extraction[p]*E.condition(t)))
    def raw(self,i,e,r):
        out=super().raw(i,e,r)
        if self.operation=='annex' or r<self.checkpoint:return out
        target=self.target
        focus=target and target['i']==i and self.intent=='pressure'
        # In focussed test, explicitly select denial instead of annex. In
        # general policy, legal denial alternatives on materially significant
        # assets compete with annexation; the policy may still never pick one.
        new=[]
        for a in out:
            if focus and a.kind=='attack' and a.target==target['j']:
                if a.item!='exploit':new.append(replace(a,item='deny:'+target['p']))
            else:
                new.append(a)
                if not focus and a.kind=='attack' and a.item=='' and a.target>=0:
                    p=self.wanted_good(i,a.target,e);t=self.w.sites[a.target]
                    fit=min(e['by'][i]['short'][p],t.geology[p]*t.extraction[p]*E.condition(t))
                    if fit>=.35 and self.will[i]<.83:
                        # Relative policy preference for a bounded coercive
                        # campaign if exhausted; no discount to attack cost.
                        new.append(replace(a,item='deny:'+p,value=a.value+.2+.8*(.83-self.will[i])))
        # A limited-held asset requires a real occupation order each turn.
        for (owner,j),(good,last) in sorted(self.denial.items()):
            if owner!=i or not self.footholds.get((i,j)):continue
            t=self.w.sites[j]
            hold_value=2.1+.8*min(2.,t.geology[good]*t.extraction[good])+.6*(1-self.will[t.owner])
            for u in self.alive(i):
                if u.domain=='land' and u.objective==j and self.targetable(u,j) and self.readiness(u,e,r)>.25:
                    if not self.pact_active(i,t.owner,r) and not (focus and self.aim_abort):
                        new.append(Action(hold_value,.85,.15,'attack',j,'hold:'+good,u.id))
        # Owner can counter-occupy even while title never changed. Penalize
        # repeated commands only through actual cost and casualties.
        for (claimant,j),(good,last) in sorted(self.denial.items()):
            if self.w.sites[j].owner!=i or not self.footholds.get((claimant,j)) or self.pact_active(i,claimant,r):continue
            t=self.w.sites[j]
            for u in self.alive(i):
                if u.domain=='land' and u.site==j and self.readiness(u,e,r)>.25:
                    value=2.3+1.3*t.geology[good]*t.extraction[good]+.5*t.factories
                    new.append(Action(value,3.3*self.c.campaign_cost,.55,'attack',j,'clear:'+str(claimant),u.id))
        return new
    def _plan(self,i,e,r,raw):
        z=super()._plan(i,e,r,raw)
        for a in z[0]:
            if a.kind=='attack':
                self.tags[a.unit]=a.item
                if a.item.startswith(('deny:','hold:','clear:')):
                    self.payment_rows.append((r,i,a.unit,a.target,a.item,a.cost,a.cash))
        return z
    def prune_denial(self,i,j):
        k=(i,j);held=self.footholds.get(k,set())
        sources=set().union(*(self.cells(u.site) for u in self.alive(i) if u.domain=='land' and u.objective==j and self.targetable(u,j) and u.moving_to<0))
        front={h for h in held if any(n in sources for n in neighbors(h))}
        seen=set(front)
        while front:
            h=front.pop()
            for n in neighbors(h):
                if n in held and n not in seen:seen.add(n);front.add(n)
        if seen:self.footholds[k]=seen
        else:self.footholds.pop(k,None);self.pressure.pop(k,None);self.denial.pop(k,None)
    def clear_pressure(self,a,b):
        super().clear_pressure(a,b)
        for i,j in list(self.denial):
            if i==a and self.w.sites[j].owner==b:
                self.denial.pop((i,j),None);self.footholds.pop((i,j),None)
    def probe_term(self,r,t):
        # Explicit peace releases only bilateral limited occupations; preview
        # exact same release while preserving third-party claim and title.
        old=self.footholds.copy()
        try:
            for i,j in self.denial:
                if (i,self.w.sites[j].owner) in ((t.buyer,t.seller),(t.seller,t.buyer)):
                    self.footholds.pop((i,j),None)
            return super().probe_term(r,t)
        finally:self.footholds=old
    def bind_compact(self,r,e,t,consents):
        if t not in consents.get(t.buyer,set()) or t not in consents.get(t.seller,set()):
            return super().bind_compact(r,e,t,consents)
        old=self.footholds.copy();release=False
        try:
            for i,j in self.denial:
                if (i,self.w.sites[j].owner) in ((t.buyer,t.seller),(t.seller,t.buyer)):
                    self.footholds.pop((i,j),None);release=True
            if release:
                with self.economic_access():e2=E.economic(self.w,r,False,self)
                # Public standing from original preview, not legacy score.
                for i,d in enumerate(e2['by']):d['score']=e['by'][i]['score']
                e=e2
        finally:self.footholds=old
        return super().bind_compact(r,e,t,consents)
    def select_attack_cell(self,i,j,candidates,center,e,r):
        p=self.active_good
        if p:
            desired=self.asset_cells[j][p]
            return min(candidates,key=lambda q:(dist(q,desired),dist(q,center),q))
        return super().select_attack_cell(i,j,candidates,center,e,r)
    def local_battle(self,i,j,units,e,r,rng):
        tagged=lambda u:self.tags.get(u.id,'')
        clears=[u for u in units if tagged(u).startswith('clear:')]
        if clears:
            for claimant in sorted({int(tagged(u).split(':')[1]) for u in clears}):
                self.clear_battle(i,j,claimant,[u for u in clears if tagged(u)=='clear:'+str(claimant)],e,r,rng)
        holds=[u for u in units if tagged(u).startswith('hold:')]
        if holds and (i,j) in self.denial and self.w.sites[j].owner!=i and not self.pact_active(i,self.w.sites[j].owner,r):
            if any(u.objective==j and self.targetable(u,j) and self.readiness(u,e,r)>.25 and u.size>.2 and u.moving_to<0 for u in holds):
                good,last=self.denial[i,j];self.denial[i,j]=(good,r)
                self.stats['paid_holds']+=1;self.oprows.append((r,i,j,'held',good))
                self.w.hostile[E.pair(i,self.w.sites[j].owner)]=r
        advance=[u for u in units if u not in holds and u not in clears]
        if not advance:return
        limited=[u for u in advance if tagged(u).startswith('deny:')]
        # If conflicting annex and deny order from same player, annex takes
        # precedence. Human interface must ask for one declared aim per site.
        limited=limited if len(limited)==len(advance) else []
        original=self.c;exploit=self.exploit.copy()
        self.active_good=tagged(limited[0]).split(':')[1] if limited else None
        if limited:self.c=replace(self.c,capture_fraction=2.);self.exploit.difference_update(u.id for u in limited)
        before=set(self.footholds.get((i,j),()))
        try:super().local_battle(i,j,advance,e,r,rng)
        finally:self.c=original;self.exploit=exploit;self.active_good=None
        after=self.footholds.get((i,j),set())
        if limited and after:
            good=tagged(limited[0]).split(':')[1];self.denial[i,j]=(good,r)
            if after-before:self.oprows.append((r,i,j,'advance',good,len(after)))
            if self.asset_cells[j][good] in after:self.oprows.append((r,i,j,'asset denied',good))
        elif not limited and self.w.sites[j].owner==i:self.denial.pop((i,j),None)
    def clear_battle(self,i,j,claimant,units,e,r,rng):
        k=(claimant,j);t=self.w.sites[j]
        if t.owner!=i or k not in self.denial or self.pact_active(i,claimant,r):return
        held=self.footholds.get(k,set());free=self.cells(j)-self.held(j)
        if not held or not free:return
        good,_=self.denial[k];desired=self.asset_cells[j][good]
        candidates=[h for h in held if any(n in free for n in neighbors(h))]
        if not candidates:return
        cell=min(candidates,key=lambda h:(dist(h,desired),h));anchor=min(h for h in free if dist(h,cell)==1)
        aa=[(u,self.army(u,e,r,footprint(free,anchor,self.postures[u.id],cell))) for u in units if u.site==j and u.moving_to<0 and self.readiness(u,e,r)>.20 and u.size>.2]
        if not aa:return
        dd=[]
        for u in self.alive(claimant):
            if u.domain!='land' or u.objective!=j or u.moving_to>=0 or not self.targetable(u,j) or (u.id,cell) in self.used_defense:continue
            # Claimant force defends the actual foothold, with support and
            # local frontage expended once. No duplicated free occupation army.
            a=self.army(u,e,r,footprint(held,cell,self.postures[u.id]))
            if any(uid==u.id for uid,_ in self.used_defense):a.support_available=False
            dd.append((u,a))
        z=engage([a for u,a in aa],[a for u,a in dd],cell,rng)
        self.stats['battles']+=1;self.stats['clear_attempts']+=1
        for u,a in aa:u.size*=1-z['attacker_loss'];u.fatigue=min(1,u.fatigue+.2);u.last_attack=r
        for u,a in dd:
            u.size*=1-z['defender_loss']/len(a.cells);u.fatigue=min(1,u.fatigue+.14);self.used_defense.add((u.id,cell))
        if z['advance']:
            held.remove(cell);self.stats['cleared_cells']+=1;self.prune_denial(claimant,j)
        self.w.hostile[E.pair(i,claimant)]=r
        t.damage=min(.85,t.damage+.35*z['damage'])
        self.roster_audit()
        self.oprows.append((r,i,j,'clear result',claimant,z['advance'],good))
    def resolve_orders(self,e,r):
        self.tags={};self.active_good=None
        out=super().resolve_orders(e,r)
        for (i,j),(good,last) in list(self.denial.items()):
            if self.w.sites[j].owner==i or last<r or self.pact_active(i,self.w.sites[j].owner,r):
                self.denial.pop((i,j),None);self.footholds.pop((i,j),None);self.pressure.pop((i,j),None)
                self.oprows.append((r,i,j,'released',good))
            else:self.prune_denial(i,j)
        return out
    def evaluate_standing(self,e,r):
        super().evaluate_standing(e,r)
        vals=[]
        for i,d in enumerate(e['by']):
            q=self.facts[-1]['actors'][i];p=self.standing_parts[-self.c.actors+i]
            # Finished output counts export proxy and actual third-party
            # services, not domestic intermediate throughput twice.
            finish=.35*q['sites']+1.55*q['power']+.4*q['export_proxy']+.4*q['service']+.7*q['whole']
            # Secured geography still counts food/condition and persistence.
            secure=.35*q.get('inhabited',q['sites'])+1.55*q['power']+.4*q['export_proxy']+.4*q['service']+.7*q.get('secure_regions',q['whole'])
            vals.append(dict(original=d['score'],finished=finish,secure=secure,legacy=d['inherited_score']))
        self.accounting.append(vals)
        for i,d in enumerate(e['by']):
            if self.standing=='original':continue
            v=vals[i][self.standing]
            if self.standing=='secure':v=min(v,mean(q[i]['secure'] for q in self.accounting[-3:]))
            d['score']=v;self.w.nations[i].scores[-1]=v
            if self.target and self.target['i']==i and self.target_rows and self.target_rows[-1]['r']==r:
                pass
        if self.target and self.target_rows and self.target_rows[-1]['r']==r:
            i=self.target['i'];self.target_rows[-1]['margin']=e['by'][i]['score']-max(d['score'] for k,d in enumerate(e['by']) if k!=i)
        return e

def game(j):
    seed,mp,model,variant,intent,metric=j;n=F.SCENARIOS[mp][0]
    modes=['G' if variant=='G' else 'A']*n
    s=build(seed,mp,modes,seed%4,'none',rounds=26,cls=OperationLab,model=model,assurance='certified' if model=='A' else 'trial',
        roster=True,politics=True,firm=True,unified=True,compact=True,intent=intent,
        maintenance='aggregate' if model=='A' else 'typed',foreign=model=='C',strict=True,return_terms=model=='C',
        operation='annex' if variant=='annex' else 'denial',standing=metric)
    s.c=replace(s.c,end_mode='crisis')
    R.FinalCrisis=Collective if model=='B' else Scheduled if model=='C' else BASE_CRISIS
    try:h,s,cr=R.run_reference(s.c,s.w,s)
    finally:R.FinalCrisis=BASE_CRISIS
    z=result(s,h)
    return dict(job=j,history=h,stats=dict(s.stats),scores=z['scores'],winner=winner(z['scores']),length=len(h),crisis=cr.start,
       target=s.target,target_rows=s.target_rows,denial=s.oprows,payments=s.payment_rows,accounting=s.accounting,
       compacts=s.compact_trace,return_log=s.handbacks,roster_error=s.roster_audit(),cap_error=z['cap_error'],stock_error=z['stock_error'],
       roles=s.c.roles,types=s.types,specials=[d for d in z['decisions'] if d['special']])
if __name__=='__main__':
    js=[(seed,mp,m,v,intent,'original') for seed,mp in ((691,'developed'),(692,'island_asym'),(693,'maritime'),(694,'eight'))
        for m in ('A','B','C') for v,intent in (('annex','baseline'),('annex','pressure'),('denial','pressure'),('denial','baseline'))]
    with (Path(__file__).parent/'operations.jsonl').open('w') as f,ProcessPoolExecutor(max_workers=6) as pool:
        for n,x in enumerate(pool.map(game,js),1):
            f.write(json.dumps(x)+'\n');f.flush();print(n,len(js),x['job'],flush=True)

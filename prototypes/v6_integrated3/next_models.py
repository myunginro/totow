"""Third integration pass: physically typed maintenance, limited local pressure,
two-checkpoint trial terms, and host-consented foreign project access."""
from objectives import *
from formation import Army, TYPES
from vertical import P

HEAVY={'artillery','mechanized','armor','engineer'}
class Revised(ObjectiveLab):
    def __init__(self,*a,maintenance='aggregate',strict=True,foreign=False,**kw):
        self.maintenance=maintenance;self.strict=strict;self.typed_supply={}
        self.allocations=[];self.foreign_enabled=foreign;self.refusal=set()
        self.handbacks=[];self.return_pending={};self.captured_from={}
        super().__init__(*a,**kw)
        if foreign:self.c=replace(self.c,foreign='offtake')
    def eligible_right(self,i,t,e,r):
        if not super().eligible_right(i,t,e,r):return False
        # Explicit automated host decision; human version requires identical
        # signed project terms. No forced foreign investment from eligibility.
        if not self.foreign_enabled:return True
        host=t.owner;bd=e['by'][i];hd=e['by'][host]
        value=.6*t.geology['oil']*min(.30,1-t.extraction['oil']) + .25*min(1.,hd['short']['oil']) - .08*max(0.,bd['score']-hd['score'])
        return value>=.45
    def negotiate(self,r,e):
        # Hold exact two-checkpoint trial: unlike the early extension pilot,
        # no change at intermediate negotiation. Restore before apply.
        hold=[]
        if self.strict:
            for p in self.provisional.values():
                if p['state']=='trial' and r<=p['trial']:
                    p['state']='await both';hold.append(p)
        try:super().negotiate(r,e)
        finally:
            for p in hold:p['state']='trial'
    def raw(self,i,e,r):
        out=super().raw(i,e,r)
        if self.intent=='pressure' and self.target and self.target['i']==i and r>=self.checkpoint:
            j,p=self.target['j'],self.target['p']
            # Retain actual foothold, but stop offensive orders once desired
            # asset is denied. This is NOT a veto on automatic title transfer
            # if acquiring that cell itself meets existing capture threshold.
            if self.asset_cells[j][p] in self.footholds.get((i,j),set()):
                out=[a for a in out if a.kind not in ('attack','prepare','raid','blockade')]
        return out
    def composition_logistics(self,e,r):
        if self.maintenance=='aggregate':
            return super().composition_logistics(e,r)
        return self.typed_logistics(e,r)
    def army(self,u,e,r,cells):
        a=super().army(u,e,r,cells)
        if self.maintenance=='aggregate' or u.domain!='land' or u.id not in self.typed_supply:return a
        fractions=self.typed_supply[u.id]
        # For split production the two actual ledgers are NON-fungible.
        # Aggregate scalar is removed only in this local-combat view.
        s=self.supply.get(u.id,1.)
        a.ready/=.55+.45*s
        ru=self.rule(u.owner)
        for k in a.comp:
            p=('works' if k in HEAVY else 'arms') if ru.output=='split' and ru.composition else self.good(u.owner,'arms')
            a.comp[k]*=.55+.45*fractions.get(p,s)
        return a
    def typed_logistics(self,e,r):
        super(P.ProductionGame,self).logistics_service(e,r)
        # Maintain fleets and armies: reassign up to 50% of already charged
        # explicit force upkeep to physical maintenance work, not extra free capacity.
        self.production_limit={}
        for i in range(self.c.actors):self.production_limit.update(self.limit_sites(i,e))
        self.supply={};self.mfg_turn={};self.typed_supply={}
        for i in range(self.c.actors):
            ru=self.rule(i)
            if ru.output=='none' or not ru.maintenance:continue
            d=e['by'][i];n=self.w.nations[i];rules=self.w.rules;units=self.alive(i)
            gross=sum(g.capacity for g in e['groups'].values() if g.key[0]==i)*rules.capacity_scale
            gross=min(gross,5.)+max(0.,gross-5.)*rules.curve
            force=max(0,n.army-1.5)+max(0,n.fleet-.5) if rules.mobilized_only else n.army+n.fleet
            rebate=max(0.,min(gross,d['capacity']+.50*rules.upkeep*force)-d['capacity'])
            d['capacity']+=rebate
            # Need is proportional to reallocated existing upkeep. Minimal forces
            # remain viable; existing food/oil costs remain unchanged.
            demand=.5*rules.upkeep*force/1.2
            total=sum(u.size for u in units)
            spent=0.;delivered=0.
            for u in sorted(units,key=lambda u:u.id):
                if demand<EPS or total<EPS:self.supply[u.id]=1.;continue
                unit_need=demand*u.size/total
                parts={self.good(i,'naval' if u.domain=='sea' else 'arms'):unit_need}
                if ru.composition and ru.output=='split' and u.domain=='land':
                    comp=self.comp(u);mix=sum(comp.values())
                    heavy=sum(comp.get(k,0.) for k in ('artillery','mechanized','armor','engineer'))/max(EPS,mix)
                    heavy=max(.1,min(.9,heavy))
                    parts={'works':unit_need*heavy,'arms':unit_need*(1-heavy)}
                unit_got=0.;self.typed_supply[u.id]={}
                for p,need in parts.items():
                    if need<=EPS:continue
                    self.asset_effect['need_'+p]+=need
                    # same type inventories, then direct manufacture with current
                    # reallocated capacity. No output synthesized when industry is idle.
                    got=0.
                    if ru.output in ('stock','dual','split'):
                        got=self.draw_supply(i,p,u.site,need,e,r)
                        if ru.trade_stock and got+EPS<need:got+=self.draw_supply(i,p,u.site,need-got,e,r,True)
                    if got+EPS<need:
                        route=self.route(e);dst=e['keys'].get(u.site)
                        candidates=[]
                        typ=p
                        for t in E.owner_sites(self.w,i):
                            if dst is None or not self.site_allowed(i,t,typ,e):continue
                            path=route.path(e['keys'][t.id],dst)
                            if path is not None:candidates.append((len(path),self.make_cost(i,t,typ,e),t.id,path))
                        for _,price,j,path in sorted(candidates):
                            qty=min(need-got,self.production_limit[j],max(0.,rebate-spent)/price)
                            qty=route.move(path,qty)
                            if qty<=EPS:continue
                            for k in path:e['edge_used'][k]=e['edge_used'].get(k,0.)+qty;assert e['edge_used'][k]<=e['edge_limit'][k]+EPS
                            self.production_limit[j]-=qty;spent+=qty*price;got+=qty;self.manufactured[p]+=qty;self.consumed[p]+=qty;self.costs['maintenance']+=qty*price
                            if got+EPS>=need:break
                    unit_got+=got;self.asset_effect['delivered_'+p]+=got
                    self.typed_supply[u.id][p]=min(1.,got/max(EPS,need))
                    self.allocations.append((r,u.owner,u.id,p,need,got))
                self.supply[u.id]=min(1.,unit_got/max(EPS,unit_need));delivered+=unit_got
            d['capacity']-=spent
            self.maintenance_rows.append((r,i,demand,delivered,rebate,spent))
            self.stats_by[i]['maint_need']+=demand;self.stats_by[i]['maint_delivered']+=delivered
            self.stats_by[i]['maint_rebate']+=rebate;self.stats_by[i]['maint_spent']+=spent
        if any(self.rule(i).route_projects for i in range(self.c.actors)):
            self.route_project_stocks(e,r)
        self.project_need=self.next_need;self.next_need=defaultdict(Counter)

def one(j):
    seed,mp,m,variant=j;n=F.SCENARIOS[mp][0]
    mode='G' if variant=='pureG' else 'A'
    # Factor independent switches, then differentiated full bundled model.
    maint='typed' if variant in ('typed','full','pureG') and (variant=='typed' or m!='A') else 'aggregate'
    assurance='certified' if variant in ('full','pureG') and m=='A' else 'trial'
    foreign=variant in ('foreign','full','pureG') and (variant=='foreign' or m=='C')
    s=build(seed,mp,[mode]*n,seed%4,'none',rounds=26,cls=Revised,model=m,assurance=assurance,
            roster=True,politics=True,firm=True,unified=True,compact=True,intent='baseline',
            maintenance=maint,foreign=foreign,strict=variant!='old')
    s.c=replace(s.c,end_mode='crisis')
    R.FinalCrisis=Collective if m=='B' else Scheduled if m=='C' else BASE_CRISIS
    try:h,s,cr=R.run_reference(s.c,s.w,s)
    finally:R.FinalCrisis=BASE_CRISIS
    z=result(s,h)
    return dict(job=j,history=h,stats=dict(s.stats),scores=z['scores'],winner=winner(z['scores']),length=len(h),crisis=cr.start,
      contracts=[vars(x) for x in s.contracts],compacts=s.compact_trace,delivery=s.delivery_rows,trial=s.provisional,assurance=s.assurance_rows,allocations=s.allocations,
      rights=[vars(x) for x in s.licenses],roster_error=s.roster_audit(),cap_error=z['cap_error'],stock_error=z['stock_error'],
      specials=[d for d in z['decisions'] if d['special']],facts=s.facts)
if __name__=='__main__':
    js=[(seed,mp,m,v) for seed,mp in ((671,'developed'),(672,'island_asym'),(673,'maritime'),(674,'eight')) for m in ('A','B','C') for v in ('old','strict','typed','foreign','full','pureG')]
    with (Path(__file__).parent/'next_models.jsonl').open('w') as f,ProcessPoolExecutor(max_workers=6) as pool:
        for n,x in enumerate(pool.map(one,js),1):
            f.write(json.dumps(x)+'\n');f.flush();print(n,len(js),x['job'],flush=True)

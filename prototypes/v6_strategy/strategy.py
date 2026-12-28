"""V6 operations/markets/claims diagnostics; predecessor behavior untouched."""
from geography import *
from integrated import *
from collections import defaultdict,Counter
from dataclasses import dataclass,replace

@dataclass(frozen=True)
class StrategyConfig(Config):
    geography:str="strip"
    contested_map:bool=True
    operations:str="baseline" # baseline, reserve, value, combined
    reserve_duration:int=3
    reserve_selective:bool=False
    reserve_lock:bool=False
    project_commitment:float=0.
    raid:bool=False
    repair_rate:float=.45
    repair_under_pressure:float=1.
    market_model:str="contract" # contract, hybrid
    firm_fraction:float=.65
    concessions:bool=False
    claim_mode:str="staged" # conditional: fast uncontested, staged on contested
    expansion_slots:int=1
    staging:bool=False
    operations_slot:int=0
    specialization:bool=False
    intel:bool=False
    # Paired comparisons intentionally preserve previous core settings.
    settlement_base:float=.35
    start_floor:float=1.2
    coordination:bool=True
    exposed_capture:bool=True
    campaign_cost:float=.75
    objective_focus:float=.8

class Strategy(Systems):
    def __init__(self,c,w,script=None):
        super().__init__(c,w);self.reserve_ready={};self.reacting={};self.raid_pending={}
        self.intel={};self.report_at={};self.deals=[];self.concession_notices={}
        self.projects={}
        self.stats["spot_volume"]=0;self.stats["broker_fees"]=0
        self.earned=Counter();self.paid=Counter();self.spot_partners=defaultdict(set)
        self.script=script
        if c.geography in ("hex","godot-region"):
            # Estate interest in an actual shared region; public interest, not separate score.
            for i,n in enumerate(w.nations):
                own=E.owner_sites(w,i);nr={w.sites[j].region for s in own for j in w.adj[s.id] if w.sites[j].owner!=i}
                self.site_estate[i]=nr or {s.region for s in own if s.id!=n.capital}
        if c.specialization:
            # Opening capital improvement choices, equal nominal 1 order / roughly 2.5 capacity.
            # No permanent national efficiency multipliers.
            for n in w.nations:
                owned=E.owner_sites(w,n.id);s=w.sites[n.capital]
                if n.trait=="industrial":
                    s.factories+=1
                elif n.trait=="commercial":
                    self.office[s.id]=max(self.office[s.id],1);s.link+=1
                elif n.trait=="agrarian":
                    t=max(owned,key=lambda x:x.geology["food"]);t.extraction["food"]=min(1,t.extraction["food"]+.3)
                else:s.warehouse+=1
    def key(self,w,s):
        if self.c.geography=="strip":return super().key(w,s)
        if self.c.arch!="regional":return E.group_key(s,w.rules)
        # Connected components inside a region, only through intact owned links.
        seen={s.id};queue=[s.id]
        for a in queue:
            for j in w.adj[a]:
                t=w.sites[j];k=E.pair(a,j)
                if j not in seen and t.region==s.region and t.owner==s.owner and E.active(t) and E.edge_cap(w,*k,*w.edges[k])>=.25:
                    seen.add(j);queue.append(j)
        return (s.owner,min(seen))
    def known_units(self,viewer,r):
        if not self.c.intel:return [(u.site,u.size,u.kind,u.objective) for u in self.alive() if u.owner!=viewer]
        return [v[:4] for (i,uid),v in self.intel.items() if i==viewer and r-v[4]<=2]
    def estimate_defense(self,t,e,r,viewer):
        if not self.c.intel:return super().estimate_defense(t,e,r,viewer)
        return 1+.85*t.fort+sum(size*.9*DOCTRINE[k]["defend"] for site,size,k,_ in self.known_units(viewer,r) if site==t.id and k!="fleet")
    def tick(self,r):
        super().tick(r);self.reacting={}
        for uid,(start,end) in list(self.reserve_ready.items()):
            if r>end or not self.next_unit_by_id(uid):self.reserve_ready.pop(uid,None)
        if self.c.intel:
            for i in range(self.c.actors):
                own=set(s.id for s in E.owner_sites(self.w,i))
                border={j for a in own for j in self.w.adj[a]}
                recon={j for (owner,j),at in self.report_at.items() if owner==i and r-at<=2}
                for u in self.alive():
                    if u.owner!=i and (u.site in border or u.site in recon):
                        # Public local visibility: presence/strength, not secret operation intent.
                        self.intel[i,u.id]=(u.site,u.size,u.kind,-1,r)
                # Old contacts are stale and expire, not magically updated.
    def readiness(self,u,e,r):
        if u.id in self.reacting:return self.reacting[u.id]
        return super().readiness(u,e,r)
    def perceived_threat(self,i,r):
        if not self.c.intel:
            return Counter(u.objective for u in self.alive() if u.owner!=i and u.objective>=0 and self.w.sites[u.objective].owner==i)
        # Adjacent reported formations imply risk to all reachable boundary sites, not exact target.
        result=Counter()
        for loc,size,kind,_ in self.known_units(i,r):
            for j in self.w.adj[loc]:
                if self.w.sites[j].owner==i:result[j]+=size*.5
        return result
    def public_value(self,i,t,e,r):
        # Acquisition and denial proxy: visible deposits/improvements, own real shortages.
        # No exact access to rival current hidden stock or plans.
        d=e["by"][i];own=E.owner_sites(self.w,i)
        resource=sum(min(2,d["short"][p])*t.geology[p]*max(.3,t.extraction[p]) for p in GOODS)
        estate=1.2 if t.region in self.site_estate[i] else 0.
        complete=.8 if any(s.region==t.region for s in own) else 0.
        return 1.4+1.1*t.factories*(1-t.damage)+.55*t.link+.35*t.population+.8*resource+estate+complete
    def military_options(self,i,e,r):
        c=self.c
        if c.operations=="baseline" and not c.raid:return super().military_options(i,e,r)
        w=self.w;policy=c.posture[i] if c.posture else "mixed"
        threat=self.perceived_threat(i,r);own=self.alive(i)
        # Preserve mobilization, movement and reinforcement as available baseline actions,
        # but discard omniscient direct-target scoring and excessive default entrenchment.
        out=[a for a in super().military_options(i,e,r) if a.kind in ("mobilize","deploy","reinforce","demobilize","scout","blockade") and not (c.intel and a.kind=="scout" and r-self.report_at.get((i,a.target),-99)<=2)]
        if c.intel and c.reserve_lock:
            out=[a for a in out if a.kind not in ("mobilize","deploy","reinforce","demobilize","scout")]
            frontier=[t for t in E.owner_sites(w,i) if any(w.sites[j].owner not in (-1,i) for j in w.adj[t.id])]
            if frontier and len(own)<4:
                pos=max(frontier,key=lambda t:(threat[t.id],self.public_value(i,t,e,r)))
                for kind in ("line","mobile","siege"):
                    out.append(Action(1.4+.38*threat[pos.id]+.18*self.public_value(i,pos,e,r)+.4*(policy=="aggressive" and kind!="line"),3.1,.9,"mobilize",pos.id,kind))
            for u in own:
                rd=self.readiness(u,e,r)
                if rd>.6 and u.size<1.5:out.append(Action(2.1+.3*threat[u.site],2.5,.6,"reinforce",u.site,unit=u.id))
                if rd<.35 and u.size>.8:out.append(Action(2.1,1.,0,"demobilize",u.site,unit=u.id))
                for dest in self.reachable(u):
                    if u.domain!="land":continue
                    opportunities=[self.public_value(i,w.sites[j],e,r) for j in w.adj[dest] if w.sites[j].owner not in (-1,i)]
                    here=[self.public_value(i,w.sites[j],e,r) for j in w.adj[u.site] if w.sites[j].owner not in (-1,i)]
                    v=1.1+.28*(max(opportunities,default=0)-max(here,default=0))+.55*(threat[dest]-threat[u.site])
                    out.append(Action(v,1.7,.3,"deploy",dest,unit=u.id))
                for j in w.adj[u.site]:
                    if w.sites[j].owner not in (-1,i) and r-self.report_at.get((i,j),-99)>2:
                        out.append(Action(1.35+.18*self.public_value(i,w.sites[j],e,r),1.25,.2,"scout",j,unit=u.id))
        if c.operations in ("reserve","combined"):
            for u in own:
                if u.domain!="land" or u.moving_to>=0 or self.readiness(u,e,r)<.5 or u.objective>=0:continue
                reachable={u.site,*self.reachable(u)}
                risky=[j for j in reachable if any(w.sites[k].owner not in (-1,i) for k in w.adj[j])]
                if not risky:continue
                active=self.reserve_ready.get(u.id,(0,-1))[1]>=r
                # One reserve covers multiple possible threats but is not a perpetual action tax.
                v=1.6+.40*max(self.public_value(i,w.sites[j],e,r) for j in risky)+.22*sum(threat[j] for j in risky)+.4*(policy=="defender")
                if (not active or self.reserve_ready[u.id][1]==r) and (not c.reserve_selective or (sum(threat[j] for j in risky)>=.7 and max(self.public_value(i,w.sites[j],e,r) for j in risky)>3.2)):
                    out.append(Action(v,1.25,.25,"reserve",u.site,unit=u.id))
                # Entrench when the unit is already protecting a high-value front.
                if u.site in risky and threat[u.site] and u.entrench_until<r+1:
                    out.append(Action(1.7+.5*threat[u.site]+.32*self.public_value(i,w.sites[u.site],e,r),1.8,.25,"entrench",u.site,unit=u.id))
        else:out+= [a for a in super().military_options(i,e,r) if a.kind=="entrench"]
        if c.operations=="reserve" and not c.raid:
            return self.filter_reserve(out+[a for a in super().military_options(i,e,r) if a.kind in ("prepare","attack")],r)
        # Selective project valuation: account for two actions, likely resistance,
        # remaining exploitation time and actual alternative peaceful investment.
        hawk={"aggressive":1.35,"defender":.80,"greed":.68}.get(policy,1.)
        for u in own:
            ready=self.readiness(u,e,r)
            if ready<.28 or r<3 or not c.war:continue
            for j in w.adj[u.site]:
                t=w.sites[j]
                if t.owner in (-1,i) or t.integration or not self.targetable(u,j) or self.pact_active(i,t.owner,r):continue
                if u.domain=="sea":
                    if w.edges[E.pair(u.site,j)][0]=="sea" and not (u.objective==j and u.task=="blockade"):
                        out.append(Action(2.0+hawk*.25*self.public_value(i,t,e,r),2.,.3,"prepare",j,"blockade",u.id))
                    continue
                friends=[v for v in own if v.site==u.site and v.domain=="land" and self.readiness(v,e,r)>.28]
                pow=sum(v.size*self.readiness(v,e,r)*DOCTRINE[v.kind]["attack"] for v in friends)
                de=self.estimate_defense(t,e,r,i)
                p=E.clamp(.5+1.4*(pow/max(.1,pow+de)-.5),.06,.94)
                value=self.public_value(i,t,e,r)
                prog=self.pressure.get((i,j),(0,-99))[0]
                horizon=min(1.,max(0.,(c.rounds-r-1)/6))
                # An exposed target with useful local capabilities can justify attacking.
                expected=value*p*(1 if de<1.8 or prog>=1 else p)*horizon
                v=hawk*(1.05+.9*expected+.35*prog-.65*self.failed[i,t.owner])
                if u.objective==j and u.prepared_at<r and u.task=="capture":
                    out.append(Action(v+1.3,3.3*c.campaign_cost,.55,"attack",j,unit=u.id))
                elif r<c.rounds-2 and u.task!="raid" and any(DOCTRINE[v.kind]["occupation"] for v in friends):
                    out.append(Action(v,2.2*c.campaign_cost,.3,"prepare",j,"capture",u.id))
                if c.raid and u.kind in ("mobile","siege","line") and (t.factories or t.link or t.geology["oil"]>2.2):
                    # Denial operation is cheaper but yields no acquisition; worth it
                    # only when the visible productive target is valuable relative to costs.
                    raid_v=hawk*(1.+.65*p*(t.factories+1.1*t.link+min(2,t.geology["oil"]*t.extraction["oil"]))-t.disruption)
                    if u.objective==j and u.task=="raid" and u.prepared_at<r:
                        out.append(Action(raid_v+1.,1.65,.35,"raid",j,unit=u.id))
                    elif r<c.rounds-2 and u.objective<0:
                        out.append(Action(raid_v,1.4,.25,"prepare",j,"raid",u.id))
        return self.filter_reserve(out,r)
    def filter_reserve(self,out,r):
        if not self.c.reserve_lock:return out
        # Preserve standing commitment unless player explicitly abandons it for a high-value operation.
        return [a for a in out if not (a.unit in self.reserve_ready and self.reserve_ready[a.unit][0]<=r<=self.reserve_ready[a.unit][1]) or a.kind in ("scout","reserve") or (a.kind in ("prepare","attack","raid") and a.value>5.2)]
    def options(self,i,e,r):
        if self.script is not None:return self.script(self,i,e,r)
        out=super().options(i,e,r)
        if self.c.staging and self.c.war and r<self.c.rounds-3:
            w=self.w;policy=self.c.posture[i] if self.c.posture else "mixed"
            friendly={t.id for t in E.owner_sites(w,i)}
            frontier={a:[j for j in w.adj[a] if w.sites[j].owner not in (-1,i) and not self.pact_active(i,w.sites[j].owner,r) and w.edges[E.pair(a,j)][0]=="land"] for a in friendly}
            frontier={a:js for a,js in frontier.items() if js}
            for u in self.alive(i):
                if u.domain!="land" or u.objective>=0 or self.readiness(u,e,r)<.4 or u.site not in friendly or not frontier:continue
                dist={u.site:0};q=[u.site];first={}
                for a in q:
                    for b in w.adj[a]:
                        k=E.pair(a,b)
                        if b in friendly and b not in dist and w.edges[k][0]=="land" and E.edge_cap(w,*k,*w.edges[k])>=.25:
                            dist[b]=dist[a]+1;first[b]=b if a==u.site else first[a];q.append(b)
                cand=[]
                for a,js in frontier.items():
                    if a not in dist:continue
                    value=max(self.public_value(i,w.sites[j],e,r) for j in js)
                    threat=self.perceived_threat(i,r)[a]
                    if policy=="defender":value=self.public_value(i,w.sites[a],e,r)+threat
                    cand.append((value/(1+.24*dist[a]),a))
                if not cand:continue
                val,a=max(cand)
                if a==u.site or a not in first:continue
                # A concrete reachable step toward the distant staging objective.
                dest=first[a]
                if a in self.reachable(u):dest=a
                v=(1.1+.60*val)*({"aggressive":1.25,"greed":.55,"defender":1.05}.get(policy,1.))
                out.append(Action(v,1.7,.3,"deploy",dest,unit=u.id))
        if self.c.intel:
            # Do not allow base fort valuation to read actual secret target choices.
            threat=self.perceived_threat(i,r)
            out=[a for a in out if a.kind not in ("fort","reserve-plan","sanction")]
            for s in E.owner_sites(self.w,i):
                if threat[s.id]>0 and s.fort<2 and s.id not in self.fort_pending:
                    out.append(Action(2.+.35*threat[s.id]+.25*self.public_value(i,s,e,r),2.8,.8,"fort",s.id))
        if self.c.repair_rate!=.45 or self.c.repair_under_pressure!=1.:
            out=[replace(a,kind="rebuild") if a.kind=="repair" else a for a in out]
        if self.c.project_commitment:
            out=[replace(a,cost=max(1.,a.cost-.85)) if a.kind=="industry" else a for a in out]
        return out
    def choose(self,i,e,r):
        if self.c.expansion_slots<=1 and not self.c.operations_slot:return super().choose(i,e,r)
        n=self.w.nations[i];d=e["by"][i];acts=self.options(i,e,r);chosen=[]
        cash=n.gold;remain=d["capacity"];procure=0.
        expansion=("survey","charter","settle")
        operations=("deploy","prepare","attack","raid","blockade","scout","reserve","entrench")
        for slot in range(self.c.slots+self.c.operations_slot):
            valid=[]
            for a in acts:
                # A separately budgeted operational command may consume one
                # additional order slot, but never extra production or treasury.
                if self.c.operations_slot:
                    count_ops=sum(x.kind in operations for x in chosen)
                    count_econ=len(chosen)-count_ops
                    if a.kind not in operations and count_econ>=self.c.slots:continue
                    if len(chosen)>=self.c.slots and count_ops==0 and a.kind not in operations:continue
                if any(x.kind==a.kind and x.target==a.target and x.item==a.item and (not self.c.coordination or x.unit==a.unit) for x in chosen):continue
                if a.unit>=0 and any(x.unit==a.unit for x in chosen):continue
                if a.kind in expansion and sum(x.kind in expansion for x in chosen)>=self.c.expansion_slots:continue
                if a.kind in ("industry","office","extract","link","warehouse","repair","rebuild","administer","fort") and any(x.kind==a.kind and x.target==a.target for x in chosen):continue
                extra=max(0,a.cost-remain)
                if extra>1.5-procure+EPS or a.cash+a.bid+2*extra>cash+EPS:continue
                v=a.value-.16*a.cost-.23*(a.cash+a.bid)-.4*extra;valid.append((v,a,extra))
            if not valid:break
            val,a,extra=max(valid,key=lambda x:(x[0],-x[1].target,x[1].kind,x[1].item,-x[1].unit))
            if val<.40:break
            chosen.append(a);remain=max(0,remain-a.cost);procure+=extra;cash-=a.cash+a.bid+2*extra
        return chosen,remain,cash,procure
    def respond(self,plans,e,r):
        # Reserve declarations cost a prior order and cannot respond until next checkpoint.
        if self.c.operations not in ("reserve","combined"):return
        acting={a.unit for chosen,*_ in plans for a in chosen if a.unit>=0 and a.kind!="reserve"}
        proposed=[]
        for i,(chosen,*_) in enumerate(plans):
            for a in chosen:
                if a.kind not in ("attack","raid"):continue
                u=self.next_unit_by_id(a.unit)
                if u and u.owner==i and u.objective==a.target and u.prepared_at<r and self.targetable(u,a.target) and self.readiness(u,e,r)>.2:
                    t=self.w.sites[a.target]
                    if t.owner not in (-1,i) and not self.pact_active(i,t.owner,r):proposed.append((t.owner,t.id))
        # The defender's standing order prioritizes the most valuable threatened asset.
        for owner,j in sorted(set(proposed),key=lambda p:(p[0],-self.public_value(p[0],self.w.sites[p[1]],e,r),p[1])):
            opts=[]
            for u in self.alive(owner):
                start,end=self.reserve_ready.get(u.id,(999,-1))
                if u.id in acting or not start<=r<=end or u.domain!="land" or self.readiness(u,e,r)<.45:continue
                if j==u.site or j in self.reachable(u):opts.append(u)
            if not opts:continue
            u=max(opts,key=lambda v:v.size*self.readiness(v,e,r));read=self.readiness(u,e,r)
            # Relocation follows owned land; origin fuel already paid for this checkpoint.
            u.site=j;u.objective=-1;u.task="";u.entrench_from=r;u.entrench_until=r
            self.reacting[u.id]=read*.82;u.fatigue=min(1,u.fatigue+.12)
            self.reserve_ready.pop(u.id,None);acting.add(u.id);self.stats["responses"]+=1
            self.event(r,"reserve_response",owner=owner,site=j,unit=u.id)
    def resolve_orders(self,e,r):
        # Optional two-stage investments spend a follow-through capacity budget
        # next checkpoint. Insufficient capacity prolongs construction rather
        # than creating a negative resource ledger. Upfront industry is cheaper.
        effective=e
        if self.c.project_commitment:
            effective=dict(e);effective["by"]=[dict(d) for d in e["by"]]
            for j,(i,due) in list(self.projects.items()):
                t=self.w.sites[j]
                if t.owner!=i or not t.pending:self.projects.pop(j,None);continue
                if due>r:continue
                d=effective["by"][i];cost=self.c.project_commitment
                paid=min(d["capacity"],cost);d["capacity"]-=paid
                self.stats["project_capacity"]+=paid
                if paid+EPS<cost:
                    t.timer=max(t.timer,2);self.projects[j]=(i,r+1);self.stats["project_delays"]+=1
                else:self.projects.pop(j,None)
        plans=[self.choose(i,effective,r) for i in range(self.c.actors)]
        self.respond(plans,e,r)
        clean=[];raids=[]
        for i,(actions,idle,cash,procure) in enumerate(plans):
            orders=[]
            for a in actions:
                u=self.next_unit_by_id(a.unit)
                if a.kind=="reserve" and u and u.owner==i and u.domain=="land":
                    self.reserve_ready[u.id]=(r+1,r+self.c.reserve_duration);self.stats["reserve_orders"]+=1
                elif a.kind=="raid" and u:raids.append((i,a,u))
                elif a.kind=="rebuild":
                    t=self.w.sites[a.target]
                    if t.owner==i:
                        pressured=any(x.objective==t.id and x.owner!=i and x.prepared_at<r for x in self.alive())
                        amount=self.c.repair_rate*(self.c.repair_under_pressure if pressured else 1.)
                        old=t.damage;t.damage=max(0,t.damage-amount);self.stats["repaired"]+=old-t.damage;self.stats["order_rebuild"]+=1
                else:
                    if u and a.kind not in ("scout",):self.reserve_ready.pop(u.id,None)
                    orders.append(a)
                    if a.kind=="scout":self.report_at[i,a.target]=r
            clean.append((orders,idle,cash,procure))
        selector=self.choose;self.choose=lambda i,e,r:clean[i]
        try:super().resolve_orders(e,r)
        finally:self.choose=selector
        if self.c.project_commitment:
            for i,(actions,*_) in enumerate(plans):
                for a in actions:
                    if a.kind=="industry" and self.w.sites[a.target].owner==i and self.w.sites[a.target].pending:self.projects[a.target]=(i,r+1)
        # Raids resolve without ownership change. Same physical readiness, local
        # defense, attrition, lasting damage and temporary disruption.
        rng=random.Random(self.c.seed*190081+r*9127)
        for i,a,u in raids:
            t=self.w.sites[a.target];q=t.owner
            if q in (-1,i) or u.size<=.2 or u.task!="raid" or u.objective!=t.id or u.prepared_at>=r or not self.targetable(u,t.id) or self.pact_active(i,q,r):continue
            ready=self.readiness(u,e,r)
            if ready<.25:continue
            defenders=[v for v in self.alive(q) if v.site==t.id and v.domain=="land" and v.moving_to<0]
            de=1.+.9*t.fort+sum(v.size*self.readiness(v,e,r)*DOCTRINE[v.kind]["defend"]*(1.65 if v.entrench_from<=r<=v.entrench_until else .78) for v in defenders)
            power=u.size*ready*DOCTRINE[u.kind]["attack"]
            p=E.clamp(.5+1.4*(power/max(.1,power+de)-.5),.06,.94);win=rng.random()<p
            u.size=max(.12,u.size-(.10 if win else .22));u.fatigue=min(1,u.fatigue+.23);u.last_attack=r
            self.stats["raids"]+=1
            if win:
                old=t.damage;t.damage=min(.85,t.damage+(.2 if u.kind=="siege" else .10));self.stats["raid_damage"]+=t.damage-old
                t.disruption=max(t.disruption,.45 if u.kind=="mobile" else .35)
                self.stats["raid_success"]+=1
            self.w.hostile[E.pair(i,q)]=r;self.trust[E.pair(i,q)]=E.clamp(self.trust[E.pair(i,q)]-.16,-1,1)
            self.event(r,"raid",actor=i,target=t.id,defender=q,success=win)
            # Disengage: renewed pressure requires another preparation order.
            u.objective=-1;u.task=""
        self.sync_forces()
        return plans
    def negotiate(self,r,preview):
        old=self.next_contract
        super().negotiate(r,preview)
        if self.c.market_model=="hybrid":
            for con in self.contracts:
                if con.id>=old:con.qty*=self.c.firm_fraction
        if not self.c.concessions:return
        w=self.w
        # Competitive claims can be exchanged for the resource opportunity the
        # other player actually values, plus compensation. No automatic ownership
        # or automatic deliveries; recipient must charter/integrate.
        for target in sorted({j for _,j in self.claims}):
            cs=[x for (i,j),x in self.claims.items() if j==target]
            if len(cs)!=2 or w.sites[target].owner>=0:continue
            t=w.sites[target];a,b=cs
            # One party values estate completion/connection; the other values a particular input.
            for buyer,loser in ((a,b),(b,a)):
                i,j=buyer.owner,loser.owner
                if self.enemy_trade(i,j,r) or (i,target) not in self.claims or (j,target) not in self.claims:continue
                if t.region not in self.site_estate[i] or t.region in self.site_estate[j]:continue
                good=max(GOODS,key=lambda p:preview["by"][j]["short"][p]*t.geology[p])
                need=preview["by"][j]["short"][good]
                if need<.25 or t.geology[good]<1.4 or w.nations[i].gold<2.:continue
                # Only agree where prospective benefit beats a modest reservation value;
                # tested against actual subsequent successful delivery, not nominal promises.
                qty=min(.8,need,t.geology[good]*.30)
                compensation=1.2
                own_net=self.public_value(i,t,preview,r)-compensation-.8*qty
                other_net=compensation+qty*min(2.,need)*2.5
                alternative=.48*self.public_value(j,t,preview,r)
                if own_net<2. or other_net<alternative:continue
                w.nations[i].gold-=compensation;w.nations[j].gold+=compensation
                self.claims.pop((j,target),None)
                self.deals.append(dict(target=target,seller=i,buyer=j,good=good,qty=qty,expires=r+8,started=False,end=0))
                self.concession_notices[j,target]=r+5
                self.stats["resource_deals"]+=1;self.event(r,"resource_deal",site=target,seller=i,buyer=j,good=good)
                break
        for z in self.deals:
            if z["started"] or z["expires"]<r:continue
            t=w.sites[z["target"]]
            if t.owner!=z["seller"] or not E.active(t):continue
            con=Contract(self.next_contract,z["seller"],z["buyer"],z["good"],z["qty"],.9,r,r+4)
            self.next_contract+=1;self.contracts.append(con);z["started"]=True;z["contract"]=con.id
            self.stats["deal_contracts"]+=1
    def settlement_options(self,i,e,r):
        out=[a for a in super().settlement_options(i,e,r) if self.concession_notices.get((i,a.target),-1)<r]
        if self.c.claim_mode=="conditional":
            claimed={j for _,j in self.claims}
            out=[replace(a,kind="charter",cost=a.cost+.9*self.c.expansion_cost) if a.kind=="survey" and a.target not in claimed else a for a in out]
        return out
    def resolve_claims(self,r,claims):
        if self.c.claim_mode!="conditional":return super().resolve_claims(r,claims)
        # A single uncontested charter can establish control with real
        # migration and integration; simultaneous new claimants instead each
        # begin a staged claim. No surprise immediate acquisition on collision.
        counts=Counter(a.target for _,a in claims);converted=[]
        for i,a in claims:
            if a.kind=="charter" and (i,a.target) not in self.claims:
                src=int(a.item)
                legal=self.w.sites[a.target].owner<0 and self.w.sites[src].owner==i and E.active(self.w.sites[src]) and self.w.sites[src].population>=1.
                if legal and counts[a.target]==1 and not any(j==a.target for _,j in self.claims):
                    self.claims[i,a.target]=Claim(i,a.target,src,1,r,r);self.stats["fast_charters"]+=1
                else:a=replace(a,kind="survey")
            converted.append((i,a))
        return super().resolve_claims(r,converted)
    def market(self,w,r,gs,route,order,gold,apply):
        if self.c.market_model!="hybrid" or self.c.diplomacy=="closed":return super().market(w,r,gs,route,order,gold,apply)
        # Real firm contracts followed by residual spot market, preserving
        # one shared physical routing capacity, gold and goods ledger.
        by,goods,paid,denied,partners=super().market(w,r,gs,route,order,gold,apply)
        # Existing contract imports sent to reserve cannot be re-exported this turn.
        original={k:{p:max(0,g.supply[p]-g.imported[p]) for p in GOODS} for k,g in gs.items()}
        for dst in order:
            g=gs[dst];buyer=dst[0]
            for p in GOODS:
                for src in order:
                    seller=src[0];s=gs[src]
                    if seller==buyer or self.enemy_trade(seller,buyer,r):continue
                    need=max(0,g.demand[p]-g.got[p])
                    if need<EPS:break
                    potential=original[src][p]
                    if potential<EPS:continue
                    path,mid=self.route_between(route,src,dst,r)
                    if path is None:continue
                    price=1.24+.18*min(2.,need);fee=.18*price if mid is not None else 0.
                    # No automatic supply to leading rival if hardline seller
                    # and scarcity is important; actual sanctions still trump all.
                    if self.c.diplomacy_appetite<.85 and w.nations[buyer].scores and w.nations[seller].scores and w.nations[buyer].scores[-1]>w.nations[seller].scores[-1]+5 and p=="oil":continue
                    q=route.move(path,min(need,potential,s.supply[p],gold[buyer]/(price+fee)))
                    if q<=EPS:continue
                    original[src][p]-=q;s.supply[p]-=q;s.exported[p]+=q
                    g.got[p]+=q;g.imported[p]+=q;gold[buyer]-=q*(price+fee);gold[seller]+=q*price
                    if mid is not None:gold[mid]+=q*fee
                    by[buyer]+=q;by[seller]+=q;goods[p]+=q;paid+=q*(price+fee)
                    partners[buyer].add(seller);partners[seller].add(buyer)
                    if apply:
                        self.stats["spot_volume"]+=q;self.stats["broker_fees"]+=q*fee;self.trade_links[seller,buyer]+=q
                        self.earned[seller]+=q*price;self.paid[buyer]+=q*(price+fee)
                        if mid is not None:self.earned[mid]+=q*fee;self.stats["spot_transit"]+=q
        return by,goods,paid,denied,partners

def run(c,trace=False,w=None,s=None):
    w=w or (make_hex_world(c) if c.geography=="hex" else E.make_world(erules(c)))
    s=s or Strategy(c,w)
    history=[];peak=Counter();trades=Counter();first=0
    for r in range(1,c.rounds+1):
        s.turn_events=[];s.tick(r)
        if c.diplomacy=="contracts":
            prior=E.economic(w,r,False,s);s.negotiate(r,prior)
        e=E.economic(w,r,True,s);s.apply_politics(e,r);s.last=e
        d=e["by"]
        history.append(dict(output=mean(x["power"] for x in d),food=mean(x["food"] for x in d),trade=e["trade"]/c.actors,dependency=mean(x["dep"] for x in d),
            scores=[x["score"] for x in d],powers=[x["power"] for x in d],food_by=[x["food"] for x in d],gold=[n.gold for n in w.nations]))
        for p in w.sites:peak[p.id]=max(peak[p.id],p.damage)
        if r<c.rounds:s.resolve_orders(e,r)
        if not first and any(x["event"] in ("battle","raid","blockade") for x in s.turn_events):first=r
        if trace:history[-1]["events"]=list(s.turn_events)
    scores=[x["score"] for x in d];win=max(range(c.actors),key=lambda i:scores[i])
    result={**c.__dict__,**{k:mean(x[k] for x in history) for k in ("output","food","trade","dependency")},
        "score":mean(scores),"scores":scores,"winner":win,"winner_gap":max(scores)-sorted(scores)[-2],"war_game":int(bool(first)),"first_war":first,
        "delivery_rate":s.stats["delivered"]/max(.01,s.stats["promised"]),
        "territories":len(w.sites),"regions":len({x.region for x in w.sites}),"neutral_left":sum(t.owner<0 for t in w.sites),
        "estate_completion":mean(sum(all(t.owner==i and E.active(t) for t in w.sites if t.region==reg) for reg in s.site_estate[i]) for i in range(c.actors)),
        "deal_delivery":sum(con.delivered for z in s.deals if z["started"] for con in s.contracts if con.id==z["contract"]),
        "peak_damage":mean(peak.values()),"final_damage":mean(t.damage for t in w.sites),
        "wealth":mean(n.gold for n in w.nations),"trait_win":w.nations[win].trait,
        **{k:s.stats[k] for k in ("battles","captures","joint_battles","raid_success","raids","raid_damage","responses","reserve_orders","repaired","settled","claim_actions","contested_claim_turns","claim_standoffs","claim_deals","resource_deals","deal_contracts","integration_stalls","promised","delivered","offers","accepted","refused","pacts","ceasefires","sanctions","stock_purchased","transit_volume","spot_volume","spot_transit","broker_fees","offices","order_repair","order_industry","order_fort","order_entrench","mobilized","damage","project_capacity","project_delays","fast_charters")}}
    if trace:result["history"]=history
    return result

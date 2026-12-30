"""Actual player exchange. Public snapshots, semantic IDs, no utility ranking."""
from hybrid_lab import *
import argparse,json,time,copy
ROUNDS=(1,2,5,8,9,11)
def rnd(v):return round(v,3)
def vec(d):return {str(k):rnd(v) for k,v in d.items()}
class Live(HybridLab):
    def __init__(self,*args,controlled=(0,),directory=None,checkpoints=ROUNDS,**kw):
        super().__init__(*args,**kw);self.controlled=controlled;self.directory=Path(directory);self.checkpoints=checkpoints;self.answered={};self.realized=[];self.requests=[];self.messages={};self.diplo_log=[]
    def public(self,i,e,r):
        d=e['by'][i];sites=[]
        for t in E.owner_sites(self.w,i):
            g=e['groups'].get(e['keys'].get(t.id))
            links=[dict(to=j,kind=self.w.edges[E.pair(t.id,j)][0],owner=self.w.sites[j].owner,cap=rnd(cap),used=rnd(used)) for j,b,k,cap,used in self.group_links(t,e,r)]
            sites.append(dict(id=t.id,region=t.region,plant=t.factories,recipes=t.recipes,geology=vec(t.geology),extract=vec(t.extraction),link=t.link,depot=t.warehouse,damage=rnd(t.damage),active=E.active(t),stock=vec(t.stock),equipment=vec(self.bins[t.id]),assets=sorted(self.installations[t.id]),routes=links,region_power=rnd(g.power) if g else 0,region_short=vec({p:max(0,g.demand[p]-g.got[p]) for p in GOODS}) if g else {},region_import=vec(g.imported) if g else {}))
        return dict(round=r,actor=i,mode=self.modes[i],nation=N.NAMES[self.types[i]],capital=self.w.nations[i].capital,power=rnd(d['power']),short=vec(d['short']),imports=vec(d['imports']),exports=vec(d['exports']),cash=rnd(self.w.nations[i].gold),standing=rnd(d['score']),will=rnd(self.will[i]),known={k:CAT[k].name for k in sorted(self.known[i])},offers={k:CAT[k].name for k in sorted(self.missions[i])},carried=self.carried[i],sites=sites,units=[dict(id=u.id,site=u.site,size=rnd(u.size),domain=u.domain,readiness=rnd(self.readiness(u,e,r))) for u in self.alive(i)],rivals=[dict(actor=j,standing=rnd(x['score']),sites=x['sites'],public_will=rnd(self.will[j])) for j,x in enumerate(e['by']) if j!=i],prior_orders=[x for x in self.realized if x['i']==i][-8:],research_history=[x for x in self.rd_trace if x[1]==i][-8:],prior_jobs=self.ongoing_before[i],funded_jobs=[dict(kind=j.action.kind,item=j.action.item,site=j.action.target,paid=rnd(j.paid),total=rnd(j.total),ticks=j.ticks,duration=j.duration) for j in self.jobs[i]],public_messages=self.messages.get(r,[]))
    def phase_metrics(self,i,e,r,raw,v,wallet,cash,reserved,eligible):
        super().phase_metrics(i,e,r,raw,v,wallet,cash,reserved,eligible)
        if i not in self.controlled or r not in self.checkpoints:return
        mapping={};menu=[]
        for a,k,rd in v:
            # Skip blocked active/finishing projects; exact engine validates combined wallet again.
            prior=self.ongoing_before[i]
            if rd and any(j['rd'] for j in prior):continue
            if not rd and any(not j['rd'] and ('industry' if j['kind']=='retrofit' else j['kind'],j['site'])==('industry' if a.kind=='retrofit' else a.kind,a.target) for j in prior):continue
            credit,_=self.local_credit(i,a,e,reserved) if not rd else (0.,[])
            dur=self.duration(a,self.rule(i),rd,k)
            if dur>1 and r+dur-1>=self.c.rounds:continue
            cost=a.cost-credit;sec='flex' if rd else 'naval' if a.kind=='shipyard' else sector(a,self);allow=1.5 if dur==1 and not rd and k==-1 and a.kind!='shipyard' else 0.
            q=wallet.quote(sec,cost/dur,allow)
            if q is None and self.rule(i).foundation and k==-1 and not rd and (a.kind in BUILD|CLAIMS or a.kind=='mobilize' and a.item in ('line','rifles','balanced','cavalry')):
                q=wallet.quote('flex',cost*1.1/dur,allow)
                if q is not None:cost*=1.1;sec='flex'
            if q is None or a.cash+a.bid+2*q[1]>cash+EPS:continue
            key=semantic(a,k,rd)
            if key in mapping:continue
            mapping[key]=(a,k,rd)
            detail=BY[facility_item(a.item)].detail if a.kind=='facility' else dict(E.recipes(self.w.rules)[a.item]) if a.kind in ('industry','retrofit') else ''
            if a.kind=='facility':
                detail=str(detail)+'; '+ self.details.get((i,a.target,a.item),(0,0,''))[2]
            menu.append(dict(key=key,conflict_group=str(self.key_action(a)),category='operation' if a.kind in OPERATIONS else 'national',kind=a.kind,item=a.item,site=a.target,unit=a.unit,design=CAT[k].name if k>=0 else None,access='mission' if isinstance(a,Sprint) else 'research' if rd else 'contractor' if k in self.temp[i] else 'known' if k>=0 else 'ordinary',work=rnd(cost),first=rnd(cost/dur+q[2]),cash=rnd(a.cash+a.bid+2*q[1]),phases=dur,sector=sec,detail=detail))
        state=self.public(i,e,r);state['wallet']=vec(wallet.left);state['cash']=rnd(cash);state['slots']=self.c.slots
        payload=dict(state=state,menu=menu,may_hold=sorted(self.missions[i]-{self.carried[i]}),note='all individually affordable project and operations candidates, not promised jointly affordable; lock up to slots national and one operation per unit; unselected actions pass; ongoing jobs and leftover manufacturing automatic')
        path=self.directory/f'r{r}_p{i}';path.mkdir(parents=True,exist_ok=True)
        rq=path/'request.json'
        if rq.exists() and json.loads(rq.read_text())!=json.loads(json.dumps(payload)):
            raise AssertionError('preflight and actual request differ: '+str(rq))
        if not rq.exists():
            tmp=path/'request.tmp';tmp.write_text(json.dumps(payload,indent=1));tmp.replace(rq)
        if getattr(self,'emit_only',False):
            v[:]=[];return
        self.requests.append(payload)
        # Agents submit independent plans. No selected orders revealed until next
        # checkpoint. Poll all players sequentially; same pre-resolution world.
        start=time.time()
        while True:
            reply=path/'reply.json'
            if reply.exists():
                try:
                    a=json.loads(reply.read_text());keys=a['orders'];hold=a.get('hold')
                    if not isinstance(keys,list) or len(keys)!=len(set(keys)) or not set(keys)<=mapping.keys():raise ValueError('invalid semantic action key')
                    if sum(mapping[k][0].kind not in OPERATIONS for k in keys)>self.c.slots:raise ValueError('national slot limit')
                    units=[mapping[k][0].unit for k in keys if mapping[k][0].kind in OPERATIONS]
                    if len(units)!=len(set(units)):raise ValueError('only one operation per unit')
                    if hold is not None and hold not in payload['may_hold']:raise ValueError('invalid hold')
                    break
                except Exception as exc:
                    (path/'error.txt').write_text(str(exc));reply.unlink()
            if time.time()-start>360:raise TimeoutError(str(path))
            time.sleep(.2)
        self.answered[i,r]=a
        # Authoritative lock acknowledgement: stale error no longer implies
        # a corrected plan is pending. Never infer accepted orders from mutable reply.
        ack=path/'accepted.json';tmp=path/'accepted.tmp'
        tmp.write_text(json.dumps(a,indent=1));tmp.replace(ack)
        if (path/'error.txt').exists():(path/'error.txt').unlink()
        sel=[mapping[k] for k in keys]
        # Strong priority only requested actions; no substitution if infeasible.
        v[:]=[(replace(a,value=1000-10*z),k,rd) for z,(a,k,rd) in enumerate(sel)]
    def choose_hold(self,i,e,r,raw,choices):
        if (i,r) in self.answered:
            h=self.answered[i,r].get('hold')
            return h if h in choices else None
        return super().choose_hold(i,e,r,raw,choices)
    def picked(self,i,r,a,k,rd):
        super().picked(i,r,a,k,rd);self.realized.append(dict(i=i,r=r,key=semantic(a,k,rd),cost=rnd(a.cost),cash=rnd(a.cash+a.bid)))
    def resolve_orders(self,e,r):
        if len(self.controlled)>1 and r in self.checkpoints:
            # Publish every independent private planning snapshot before any
            # reply is read. Deep-copy pre-resolution state, no side effects.
            for i in self.controlled:
                clone,ce=copy.deepcopy((self,e));clone.emit_only=True
                clone._plan(i,ce,r,clone.raw(i,ce,r))
        super().resolve_orders(e,r)
        for (i,rr),a in self.answered.items():
            if rr!=r:continue
            actual=[x['key'] for x in self.realized if x['i']==i and x['r']==r]
            path=self.directory/f'r{r}_p{i}'
            (path/'executed.json').write_text(json.dumps(dict(ordered=a['orders'],executed=actual,not_executed=[k for k in a['orders'] if k not in actual]),indent=1))
        # Nonbinding public statements released only after every plan locks,
        # visible next controlled round; actual treaty engine remains automatic.
        msgs=[dict(actor=i,message=a.get('message','')) for (i,rr),a in self.answered.items() if rr==r and a.get('message')]
        if msgs:
            for nr in self.checkpoints:
                if nr>r:self.messages[nr]=msgs;break
def main():
    p=argparse.ArgumentParser();p.add_argument('case',choices=['importer','hub','exporter','multi']);p.add_argument('mode');p.add_argument('directory',type=Path);p.add_argument('--rounds',type=int,default=14);p.add_argument('--checkpoints',default='1,2,5,8,9,11');a=p.parse_args()
    settings={'importer':(542,'developed',2,'damage'),'hub':(543,'island_asym',3,'cut'),'exporter':(544,'developed',0,'none'),'multi':(571,'developed',0,'none')}
    seed,mapname,rot,shock=settings[a.case]
    modes=list(a.mode) if a.case=='multi' else [a.mode,'G','G','G'];controlled=tuple(range(4)) if a.case=='multi' else (0,)
    s=build(seed,mapname,modes,rot,shock,rounds=a.rounds,cls=Live,controlled=controlled,directory=a.directory,checkpoints=tuple(map(int,a.checkpoints.split(','))))
    h,s,_=run_reference(s.c,s.w,s);z=result(s,h)
    z.update(answers=[dict(i=i,r=r,**a) for (i,r),a in s.answered.items()],actual=s.realized,confirmed=[dict(i=i,r=r,ordered=a['orders'],executed=[q['key'] for q in s.realized if q['i']==i and q['r']==r]) for (i,r),a in s.answered.items()])
    a.directory.mkdir(parents=True,exist_ok=True);(a.directory/'outcome.json').write_text(json.dumps(z,indent=1));print('FINISHED',z['scores'],flush=True)
if __name__=='__main__':main()

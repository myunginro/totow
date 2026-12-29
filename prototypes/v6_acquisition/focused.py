"""Paired real engineering decisions and binding import-dependence cases.
Scripted interventions, not human playtests or balanced opening maps.
"""
from study import *
from maritime import ImportPower
from play import label

class SeaStudy(ImportPower,Study):
    pass

def sea(job):
    seed,mode,cut=job
    c=minimal_config(seed,4,3,'island',True,('commercial','industrial','fortress','maneuver'),fixed=True,rounds=24)
    s=SeaStudy(c,make_hex_world(c),MOD[mode],cut)
    h,s,_=run_reference(c,s.w,s)
    return dict(seed=seed,mode=mode,cut=int(cut),score=h[-1]['scores'][0],pre=h[7]['scores'][0],
         pre_import=mean(s.metrics[r]['oil_import'] for r in range(4,9)),
         mid_import=mean(s.metrics[r]['oil_import'] for r in range(9,15)),
         mid_power=mean(s.metrics[r]['power'] for r in range(9,15)),
         mid_readiness=mean(h[r-1]['operational'][0] for r in range(9,15)),
         late_power=mean(s.metrics[r]['power'] for r in range(15,21)),
         installs=sum(x[1]==0 for x in s.facility_trace),rd=s.stats_by[0]['rd_completed'],
         cap_error=max(max(0,x['paid']+x['direct']-x['gross']-x['procure']) for x in s.audit),
         stock_error=max(abs(s.manufactured[p]-s.consumed[p]-s.discarded[p]-sum(b[p] for b in s.bins.values())) for p in PRODUCTS))

class Decision(Study):
    def __init__(self,c,w,mode,item,targets,arm):
        super().__init__(c,w,MOD[mode]);self.item=item;self.targets=targets;self.arm=arm
        self.intent={};self.selected=[];self.choice_details=[]
    def phase_metrics(self,i,e,r,raw,v,wallet,cash,reserved,eligible):
        super().phase_metrics(i,e,r,raw,v,wallet,cash,reserved,eligible)
        if i!=0:return
        # The intervention chooses between the same two real site developments.
        k0=IDS[self.item]
        commodity={'drilling':'oil','irrigation':'food','oreworks':'ore'}[self.item]
        if self.arm=='learn':
            plan={1:('research',None),3:('bundle',self.targets[0]),5:('bundle',self.targets[1])}
        else:
            typ='base' if self.arm=='base' else 'bundle'
            plan={1:(typ,self.targets[0]),3:(typ,self.targets[1])}
        if r not in plan:return
        typ,target=plan[r]
        match=[]
        for a,k,rd in v:
            if (typ=='research' and rd and k==k0 or typ=='base' and not rd and k==-1 and a.kind=='extract' and a.item==commodity and a.target==target or typ=='bundle' and not rd and k==k0 and a.kind=='facility' and a.item==self.item+'|extract|'+commodity and a.target==target):
                match.append((a,k,rd))
        self.intent[r]=(typ,target)
        if match:
            a,k,rd=match[0];credit,_=self.local_credit(i,a,e,reserved) if not rd else (0.,[])
            self.choice_details.append(dict(round=r,kind=typ,site=a.target,known=k in self.known[0],available=True,cost=a.cost-credit,cash=a.cash+a.bid,duration=self.duration(a,self.rule(i),rd,k),capacity=sum(wallet.left.values()),treasury=cash))
            self.manual[i,r]=[dict(kind=a.kind,item=a.item,target=a.target,card=label(a,k,rd))]
        else:self.choice_details.append(dict(round=r,kind=typ,site=target,available=False))
        v[:]=[(a,k,rd) for a,k,rd in v if a.kind in OPERATIONS]+match
    def picked(self,i,r,a,k,rd):
        super().picked(i,r,a,k,rd)
        if i==0 and r in self.intent and a.kind not in OPERATIONS:
            self.selected.append(dict(round=r,kind=a.kind,item=a.item,target=a.target,total=a.cost,cash=a.cash+a.bid,known=k in self.known[0],duration=self.duration(a,self.rule(i),rd,k)))

def decision(job):
    seed,item,arm=job
    c=minimal_config(seed,3,3,'continental',True,('industrial','fortress','expansion'),fixed=True,rounds=18,slots=1)
    w=make_hex_world(c);targets=[t.id for t in E.owner_sites(w,0)[:2]]
    assert len(targets)==2
    commodity={'drilling':'oil','irrigation':'food','oreworks':'ore'}[item]
    for t in E.owner_sites(w,0):
        t.population=max(t.population,2.);t.factories=max(t.factories,1);t.pending=0;t.recipes={'standard':t.factories}
        t.geology[commodity]=max(t.geology[commodity],3.);t.extraction[commodity]=.5
    w.nations[0].gold=25.
    s=Decision(c,w,'open',item,targets,arm);h,s,_=run_reference(c,w,s)
    completed=[x for x in s.facility_trace if x[1]==0 and x[2] in targets and facility_item(x[3])==item]
    return dict(seed=seed,item=item,arm=arm,score=h[-1]['scores'][0],early_power=mean(x['powers'][0] for x in h[:5]),mid_power=mean(x['powers'][0] for x in h[5:12]),readiness=mean(x['operational'][0] for x in h),
       planned=len(s.intent),selected=len(s.selected),target_completions=len(completed),research_finished=int(IDS[item] in s.known[0]),
       selected_cost=sum(z['total'] for z in s.selected),selected_cash=sum(z['cash'] for z in s.selected),practice_turns=s.asset_practice[0][item],details=json.dumps(s.choice_details),orders=json.dumps(s.selected),
       cap_error=max(max(0,x['paid']+x['direct']-x['gross']-x['procure']) for x in s.audit),
       stock_error=max(abs(s.manufactured[p]-s.consumed[p]-s.discarded[p]-sum(b[p] for b in s.bins.values())) for p in PRODUCTS))

if __name__=='__main__':
    stage=sys.argv[1]
    if stage=='sea':
        jobs=list(product(range(131,134),('none','G','H','fresh','program','H_program','open'),(False,True)));func=sea
    elif stage=='decision':
        jobs=list(product(range(141,144),('drilling','irrigation','oreworks'),('base','commission','learn')));func=decision
    else:raise ValueError(stage)
    with ProcessPoolExecutor(max_workers=6) as p:rows=list(p.map(func,jobs))
    assert max(r['cap_error'] for r in rows)<1e-6 and max(r['stock_error'] for r in rows)<1e-6
    write(stage+'_focused.csv',rows)
    print(stage,len(rows),flush=True)

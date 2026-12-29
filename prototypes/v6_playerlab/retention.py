"""Explicit hold/release checkpoint experiment using three-turn project access.
One agent controls planning and the retained design at three consecutive turns.
"""
import play as play_module
from play import *
from acquisition import AcquisitionGame,M
from contracts import ContractGame
from present import group
play_module.CHECKPOINTS=(5,6,7)
class PlanningCase(CaseGame,AcquisitionGame,ContractGame):
    def __init__(self,c,w,choices,stop,holds):
        super().__init__(c,w,M['Hybrid_plan'],'none',choices,stop)
        self.holds=holds;self.retention_events={}
    def phase_metrics(self,i,e,r,raw,v,wallet,cash,reserved,eligible):
        try:super().phase_metrics(i,e,r,raw,v,wallet,cash,reserved,eligible)
        finally:
            if i==0 and r in self.snap:
                z=self.snap[r];k=self.plan_hold[0]
                z['retention']=dict(design=CAT[k].name if k is not None else None,age=r-self.first_shown[0]+1 if k is not None else 0,choices=['hold','release'],max_turns=3,hold_expires_if_played_or_learned=True,prior=self.retention_events.copy(),portfolio=[CAT[j].name for j in sorted(self.temp_deck[0])])
    def _plan(self,i,e,r,raw):
        z=super()._plan(i,e,r,raw)
        if i==0 and r in self.holds:
            d=self.holds[r];assert d in ('hold','release')
            before=self.plan_hold[i]
            if d=='release':self.plan_hold[i]=None
            self.retention_events[r]=dict(choice=d,available_next=CAT[before].name if self.plan_hold[i] is not None and r-self.first_shown[i]+1<3 else None)
        return z
def run_retention(orders,stop=None):
    c=minimal_config(48,3,3,'continental',False,('expansion','industrial','maneuver'),fixed=True,rounds=22)
    s=PlanningCase(c,make_hex_world(c),{int(r):v['actions'] for r,v in orders.items()},stop,{int(r):v['retention'] for r,v in orders.items()})
    try:h,s,cr=run_reference(c,s.w,s)
    except StopIteration:
        snap=s.snap[stop];g=group(snap);snap['projects']=g;return snap
    return dict(score=rnd(h[-1]['scores'][0]),rank=1+sum(x>h[-1]['scores'][0] for x in h[-1]['scores']),mean_readiness=rnd(mean(x['operational'][0] for x in h)),known=[CAT[k].name for k in sorted(s.known[0])],realized=dict(s.realized),retention=s.retention_events,assets={str(t.id):sorted(s.installations[t.id]) for t in s.w.sites if t.owner==0 and s.installations[t.id]})
if __name__=='__main__':
    a=sys.argv[1];p=Path(sys.argv[2]);orders=json.loads(p.read_text()) if p.exists() else {}
    stop=None if a=='finish' else int(a)
    assert set(map(int,orders))=={r for r in play_module.CHECKPOINTS if stop is None or r<stop}
    print(json.dumps(run_retention(orders,stop),indent=1))

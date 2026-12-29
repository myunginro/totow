"""Test a smaller design offer plus ordinary contract offers in the SAME hand.
No extra card slots or discount stacking. New experiments only."""
import experiments as X
from experiments import *
class Hybrid(VerticalGame):
    def refresh(self,i,raw,e,r):
        super().refresh(i,raw,e,r)
        if self.rule(i).lifecycle!='V' or self.rule(i).offer_hand!=1:return
        self.offer_hand[i]=self.weighted(i,range(len(OFFERS)),2,raw,e,True)
        assert len(self.offer_hand[i])+len(self.temp[i])<=3
    def variants(self,i,raw,e,r,eligible):
        out=super().variants(i,raw,e,r,eligible)
        ru=self.rule(i)
        if ru.lifecycle!='V' or ru.offer_hand!=1:return out
        # Existing V relief wraps ordinary work only. Discard strictly dominated
        # terms, as in J. There is never a wrapper around a specialist design.
        base={self.key_action(a):a for a,k,rd in out if k==-1 and not rd}
        return [(a,k,rd) for a,k,rd in out if not is_offer(k) or self.key_action(a) not in base or a.cost<base[self.key_action(a)].cost-EPS or a.cash<base[self.key_action(a)].cash-EPS or self.duration(a,ru,False,k)<self.duration(base[self.key_action(a)],ru,False,-1)]
def run(job):
    seed,topo,pair,flip=job
    a,b=pair;c=minimal_config(seed,2,4 if topo=='corridor' else 3,topo,topo=='corridor',roles=('industrial','maneuver'),fixed=False,rounds=26)
    s=Hybrid(c,make_hex_world(c),(MODES[b],MODES[a]) if flip else (MODES[a],MODES[b]));h,s,cr=run_reference(c,s.w,s)
    aa,bb=h[-1]['scores'];margin=bb-aa if flip else aa-bb
    return dict(seed=seed,map=topo,mode=a+' vs '+b,shock='none',rounds=26,crisis=True,flip=flip,margin=margin,win=1 if margin>EPS else .5 if abs(margin)<EPS else 0,assets=sum(s.paid_assets.values()),played=len(h))
if __name__=='__main__':
    MODES['hybrid']=rules('V',bundles=True,relief=True,offer_hand=1)
    X.VerticalGame=Hybrid
    if sys.argv[1]=='mixed':
        j=list(cart(range(28,31),('continental','corridor'),(('hybrid','V_bundle'),('hybrid','J_bundle'),('hybrid','G_bundle')),(False,True)))
        with ProcessPoolExecutor(max_workers=6) as p:rows=list(p.map(run,j))
        write('hybrid_mixed',rows)
    else:X.batch('hybrid',jobs(range(28,31),MAPS,('hybrid','V_bundle','J_bundle','G_bundle'),crisis=True))

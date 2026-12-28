"""V6 fictional board-game aftermath diagnostic. Reuses formation profiles.
No historical calibration. Does not alter integrated game combat or score."""
from pathlib import Path
import sys
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'v6_formations'))
from formation import profile, normalize, RECIPES, TYPES, engage, Army
from dataclasses import dataclass
import random, math
from itertools import product
from statistics import mean
import csv

@dataclass
class Component:
    kind:str
    strength:float=1.
    condition:float=1.
    experience:float=0.
    def combat_mass(self):
        return self.strength*self.condition

@dataclass
class Roster:
    units:list
    cohesion:float=1.
    supply:float=1.
    def comp(self):
        result={}
        for unit in self.units:
            result[unit.kind]=result.get(unit.kind,0.)+unit.combat_mass()
        return result
    def raw_strength(self):return sum(u.strength for u in self.units)
    def apply_losses(self,fraction,rng):
        """Bounded component loss. Similar components may emerge differently.
        Loss budget conserved; excess for a destroyed unit rolls to others."""
        target=min(self.raw_strength(),max(0.,fraction)*self.raw_strength())
        weights=[rng.uniform(.7,1.3)*u.strength for u in self.units]
        old=self.raw_strength()
        left=target
        for _ in range(len(self.units)+1):
            if left<1e-10:break
            total=sum(w for u,w in zip(self.units,weights) if u.strength>1e-10)
            if total<=0:break
            requested=left
            for u,w in zip(self.units,weights):
                if u.strength<=1e-10:continue
                lost=min(u.strength,requested*w/total)
                u.strength-=lost;left-=lost
        assert abs(old-self.raw_strength()-target)<1e-7
        return target

def make_roster(recipe,budget,cohesion,supply):
    comp=normalize(RECIPES[recipe],budget)
    # roster instances retain their own fractional nominal strengths; paid
    # equivalent recruitment budget rather than identical headcount.
    units=[Component(k,v/RECIPES[recipe][k]) for k,v in comp.items() for _ in range(RECIPES[recipe][k])]
    return Roster(units,cohesion,supply)

def aftermath(victor,defender,loss,entrenched,threshold,mode='cohesion',available=3,exploit=True):
    """A victorious board-game engagement has already happened; test aftermath.
    Integer distances are abstract map cells. available denotes a physically
    supplied contiguous friendly withdrawal corridor; if none, disorganization
    is possible but no fictional teleport. Exploitation requires declared order.
    No second battle or automatic repeated attack."""
    pd=profile(defender.comp());pv=profile(victor.comp())
    hold=pd['hold']/max(.001,pd['size'])
    defender.cohesion=max(0.,defender.cohesion-.23-1.25*loss-.18*(1-defender.supply))
    if entrenched:defender.cohesion=min(1.,defender.cohesion+.17)
    defender.cohesion=min(1.,defender.cohesion+.12*(hold-1.))
    if mode=='local':
        state='local';wanted=1
    elif defender.cohesion>=threshold+.15:
        state='local';wanted=1
    elif defender.cohesion>=threshold:
        state='withdraw';wanted=2
    else:
        state='rout';wanted=3
    retreat=min(available,wanted)
    # If withdrawal corridor ends, army stops/disorganizes; don't award remote
    # cells to attacker or assume instant destruction.
    if retreat<wanted:state='blocked'
    usable=pv['mobility']*victor.cohesion*victor.supply
    extra=max(0,min(2,math.floor(usable*2.1-.35))) if exploit else 0
    can_occupy=pv['occupation']>.15
    advance=min(retreat,1+extra) if can_occupy else 0
    return dict(state=state,retreat=retreat,advance=advance,cohesion=defender.cohesion,
                exploitation=extra,exposed=max(0,retreat-advance))

def experiment():
    rows=[]
    for att,defn,entrenched,ds,vs,threshold,seed,mode in product(
        ('line','mobile','siege','armor'),('line','mobile','siege'),(False,True),(.55,1.),(.55,1.),
        (.30,.45,.60),range(12),('local','cohesion')):
        rng=random.Random(seed)
        # Paired conditional shock: identical paid budgets, initial strength and
        # attrition across rule variants. No inference about battle win rates.
        va=make_roster(att,3,.60+.34*rng.random(),vs)
        da=make_roster(defn,3,.65+.34*rng.random(),ds)
        loss=.13+.16*rng.random()
        va.apply_losses(.06+.13*rng.random(),rng);da.apply_losses(loss,rng)
        result=aftermath(va,da,loss,entrenched,threshold,mode)
        rows.append(dict(attacker=att,defender=defn,entrenched=entrenched,defender_supply=ds,victor_supply=vs,threshold=threshold,seed=seed,mode=mode,**result))
    out=[]
    for mode,threshold,entrenched,vs in product(('local','cohesion'),(.30,.45,.60),(False,True),(.55,1.)):
        xs=[x for x in rows if (x['mode'],x['threshold'],x['entrenched'],x['victor_supply'])==(mode,threshold,entrenched,vs)]
        out.append(dict(mode=mode,threshold=threshold,entrenched=entrenched,victor_supply=vs,cases=len(xs),
                        advance=round(mean(x['advance'] for x in xs),4),retreat=round(mean(x['retreat'] for x in xs),4),
                        rout=round(mean(x['state']=='rout' for x in xs),4),exposed=round(mean(x['exposed'] for x in xs),4)))
    # Composition slice, not a battle win probability.
    for name,rs in [('aftermath_raw.csv',rows),('aftermath_summary.csv',out)]:
        with open(Path(__file__).parent/name,'w',newline='') as f:
            w=csv.DictWriter(f,fieldnames=list(rs[0]));w.writeheader();w.writerows(rs)
    print('conditional evaluations',len(rows))
if __name__=='__main__':experiment()

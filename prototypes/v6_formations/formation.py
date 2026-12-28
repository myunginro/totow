"""Fictional board-game combat kernel; dimensionless stats, not a real combat model."""
from dataclasses import dataclass
from math import sqrt
from collections import deque
import random

DIR=((1,0),(0,1),(-1,1),(-1,0),(0,-1),(1,-1))
def neighbors(p):return [(p[0]+a,p[1]+b) for a,b in DIR]
def dist(a,b):
    x,y=a[0]-b[0],a[1]-b[1]
    return max(abs(x),abs(y),abs(x+y))
def connected(cells):
    if not cells:return False
    start=min(cells);seen={start};q=[start]
    for p in q:
        for n in neighbors(p):
            if n in cells and n not in seen:seen.add(n);q.append(n)
    return seen==set(cells)

# attack, holding, support, mobility, fuel, recruitment cost
TYPES={
 'rifle':(1.,1.4,.1,1.,.25,1.),
 'artillery':(.85,.45,2.,.65,.48,1.45),
 'cavalry':(1.05,.65,.15,1.8,.30,1.1),
 'mechanized':(1.35,.9,.22,1.75,.68,1.6),
 'armor':(1.65,.75,.24,1.45,.85,1.9),
 'engineer':(.65,1.2,.35,.85,.28,1.2),
}
RECIPES={
 'line':{'rifle':7,'artillery':1,'engineer':2},
 'mobile':{'rifle':3,'cavalry':3,'mechanized':3,'armor':1},
 'siege':{'rifle':4,'artillery':5,'engineer':1},
 'armor':{'rifle':2,'mechanized':2,'armor':5,'engineer':1},
 'rifles':{'rifle':10},'guns':{'artillery':10},
 'cavalry':{'cavalry':10},
 'balanced':{'rifle':4,'artillery':2,'mechanized':2,'armor':1,'engineer':1},
}
WIDTH={'compact':1,'line':3,'depth':4,'spread':5}
def normalize(recipe,budget=1.,paid=True):
    den=sum(v*(TYPES[k][5] if paid else 1) for k,v in recipe.items())
    return {k:v*budget/den for k,v in recipe.items() if v>0}
def profile(comp):
    mass=sum(comp.values())
    stats=[sum(v*TYPES[k][i] for k,v in comp.items()) for i in range(6)]
    return dict(size=mass,attack=stats[0],hold=stats[1],support=stats[2],
                mobility=stats[3]/max(.001,mass),fuel=stats[4],cost=stats[5],
                occupation=sum(v for k,v in comp.items() if k!='artillery'))
def footprint(cells,anchor,posture,toward=None):
    """Connected legal footprint. A line prefers cells at the enemy-facing distance;
    depth permits rear cells. No free disconnected components."""
    cells=set(cells)
    if not cells:return set()
    if anchor not in cells:anchor=min(cells,key=lambda p:(dist(p,anchor),p))
    used={anchor}
    while len(used)<min(WIDTH[posture],len(cells)):
        opts={n for p in used for n in neighbors(p) if n in cells-used}
        if not opts:break
        if toward is None:key=lambda p:(dist(p,anchor),p)
        elif posture=='line':key=lambda p:(abs(dist(p,toward)-dist(anchor,toward)),dist(p,anchor),p)
        elif posture=='depth':key=lambda p:(dist(p,anchor)+.35*dist(p,toward),p)
        else:key=lambda p:(dist(p,toward),dist(p,anchor),p)
        used.add(min(opts,key=key))
    return used
@dataclass
class Army:
    comp:dict
    cells:set
    ready:float=1.
    entrenched:bool=False
    fatigue:float=0.
    support_available:bool=True
    def __post_init__(self):
        if not connected(self.cells):raise ValueError('disconnected footprint')
    def redeploy(self,cells,allowed,steps=1):
        cells=set(cells)
        if not connected(cells) or not cells<=set(allowed):return False
        # All destination cells must be reachable from some occupied cell.
        seen=set(self.cells);q=deque((p,0) for p in seen)
        while q:
            p,d=q.popleft()
            if d>=steps:continue
            for n in neighbors(p):
                if n in allowed and n not in seen:seen.add(n);q.append((n,d+1))
        if not cells<=seen:return False
        self.cells=cells;self.fatigue=min(1.,self.fatigue+.15);self.entrenched=False
        return True
    def power(self,cell,attacking,mode='local'):
        p=profile(self.comp);n=len(self.cells)
        if attacking:
            face=sum(dist(h,cell)==1 for h in self.cells)
            if not face:return 0.
            committed=face/n if mode=='local' else 1.
            # Other components provide limited support, not a second full army.
            power=p['attack']*committed+p['support']*min(.30,1-committed+.12)*self.support_available
        else:
            if cell not in self.cells:return 0.
            committed=1/n if mode=='local' else 1.
            power=(p['hold']*committed+p['support']*min(.22,1-committed+.10)*self.support_available)*(1.45 if self.entrenched else .85)
        return power*self.ready*(1-.35*self.fatigue)
def engage(attackers,defenders,cell,rng,mode='local',fort=0.,terrain=1.,noise=True):
    """One explicit local engagement. Support from any army is expended once per
    integrated order/checkpoint; the caller budgets multiple engagements."""
    a=sum(u.power(cell,True,mode) for u in attackers)
    d=.12+.22*fort+terrain*sum(u.power(cell,False,mode) for u in defenders)
    p=max(.03,min(.97,.5+1.35*(a/max(.001,a+d)-.5))) if a>0 else 0.
    win=(rng.random()<p if noise else p>.5)
    can_hold=sum(profile(u.comp)['occupation']*u.ready for u in attackers if u.power(cell,True,mode)>0)>.18
    # No occupation by an artillery-only formation. Attrition is dimensionless
    # fractional strength, not casualty counts or real-world predictions.
    al=.065 if win else .17
    dl=.15 if win else .06
    return dict(p=p,win=win,advance=win and can_hold,attacker_loss=al,defender_loss=dl,
                attack=a,defense=d,damage=min(.20,.025+.035*sum(profile(u.comp)['support'] for u in attackers)))

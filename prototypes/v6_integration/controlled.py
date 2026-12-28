"""Scripted contexts with fixed initial state and matched RNG. Not policy balance."""
from integrated import *
from sweep import write

def campaign(seed,kind,defended,intervene,exposed=True):
    c=Config(actors=3,width=3,frontier=True,seed=seed,topology="continental",rounds=10,
             diplomacy="closed",coordination=True,exposed_capture=exposed,campaign_cost=.75)
    w=E.make_world(erules(c));s=Systems(c,w)
    a,b=next((a,b) if w.sites[a].owner==0 else (b,a) for a,b in sorted(w.edges) if {w.sites[a].owner,w.sites[b].owner}=={0,1})
    target=w.sites[b];target.factories=3;target.recipes={"standard":3};target.link=2
    # Same starting assets, local availability and budget in both branches.
    for t in w.sites:
        for p in GOODS:t.geology[p]=max(t.geology[p],3.0);t.extraction[p]=.85
    s.units=[];lead=s.spawn(0,kind,a,2.4,1)
    if kind=="siege":support=s.spawn(0,"line",a,1.6,1)
    else:support=None
    if defended:
        v=s.spawn(1,"line",b,2.4,1);v.entrench_from=1;v.entrench_until=4;target.fort=1
    else:s.spawn(1,"line",next(t.id for t in w.sites if t.owner==1 and t.id!=b),1.5,1)
    s.spawn(2,"line",w.nations[2].capital,1.5,1);s.sync_forces()
    # Use the actual budget-constrained order selector with scripted candidate
    # menus. After campaign, allow ordinary peaceful production/repair.
    normal=s.options
    def options(i,e,r):
        opts=[a for a in normal(i,e,r) if a.kind in ("extract","industry","link","warehouse","repair","stabilize","administer")]
        if i==0 and intervene and r<=4 and target.owner==1:
            for u in (lead,support):
                if u is None or u.size<=.2:continue
                if r==1:opts.append(Action(20,1.65,.3,"prepare",b,"capture",u.id))
                elif u.objective==b:opts.append(Action(20,2.475,.55,"attack",b,unit=u.id))
        return opts
    s.options=options
    first=None;score0=None;peak_damage=0
    for r in range(1,c.rounds+1):
        s.tick(r);e=E.economic(w,r,True,s);s.apply_politics(e,r)
        if r==1:score0=[d["score"] for d in e["by"]]
        if r<c.rounds:s.resolve_orders(e,r)
        peak_damage=max(peak_damage,target.damage)
        if target.owner==0 and first is None:first=r
    scores=[d["score"] for d in e["by"]]
    return dict(seed=seed,kind=kind,defended=defended,intervene=intervene,capture=int(target.owner==0),first_capture=first or 0,
                battles=s.stats["battles"],joint=s.stats["joint_battles"],damage=target.damage,peak_damage=peak_damage,attacker=scores[0],defender=scores[1],neutral=scores[2],
                relative=scores[0]-max(scores[1:]),initial_relative=score0[0]-max(score0[1:]))
def main():
    rows=[]
    for kind in ("line","mobile","siege"):
        for defended in (False,True):
            for seed in range(28000,28032):
                a=campaign(seed,kind,defended,True);b=campaign(seed,kind,defended,False)
                a.update(delta_attacker=a["attacker"]-b["attacker"],delta_defender=a["defender"]-b["defender"],delta_neutral=a["neutral"]-b["neutral"],delta_relative=a["relative"]-b["relative"])
                rows.append(a)
    write("controlled_raw.csv",rows)
    groups=[]
    for kind in ("line","mobile","siege"):
        for defended in (False,True):
            xs=[x for x in rows if x["kind"]==kind and x["defended"]==defended]
            groups.append(dict(kind=kind,defended=defended,games=len(xs),**{k:round(mean(x[k] for x in xs),4) for k in ("capture","battles","joint","damage","peak_damage","delta_attacker","delta_defender","delta_neutral","delta_relative")},positive_relative=round(mean(x["delta_relative"]>0 for x in xs),4)))
    write("controlled_summary.csv",groups)
if __name__=="__main__":main()

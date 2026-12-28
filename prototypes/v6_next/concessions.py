"""Foreign equity diagnostic: same paid factory budget, consent and output-
linked royalty. Asset remains host-owned; no new standing for contract."""
from civil_lab import *

class Concession(Strategy):
    def __init__(self,c,w,host,share,cancel):
        super().__init__(c,w);self.host=host;self.share=share;self.cancel_at=cancel;self.project=None
    def resolve_orders(self,e,r):
        plans=[self.choose(i,e,r) for i in range(self.c.actors)];clean=[]
        for i,(acts,idle,cash,procure) in enumerate(plans):
            kept=[]
            for a in acts:
                if a.kind=='concession':
                    t=self.w.sites[a.target]
                    if i==0 and t.owner==self.host and self.share<=.65 and E.active(t) and self.project is None:
                        t.factories+=1;t.pending+=1;t.timer=2;t.recipes['standard']=t.recipes.get('standard',0)+1;t.pending_recipe='standard'
                        self.project=(a.target,r+2)
                    else:raise AssertionError('unapproved concession')
                else:kept.append(a)
            clean.append((kept,idle,cash,procure))
        orig=self.choose;self.choose=lambda i,e,r:clean[i]
        try:return super().resolve_orders(e,r)
        finally:self.choose=orig
    def apply_politics(self,e,r):
        super().apply_politics(e,r)
        if self.project is None:return
        sid,ready=self.project;t=self.w.sites[sid]
        if r<ready or (self.cancel_at and r>=self.cancel_at) or t.owner!=self.host or not E.active(t) or sid not in e['keys']:return
        group=e['groups'][e['keys'][sid]]
        # A bounded share of the actual tax earned on the factory's share of
        # group output. This is a transfer, not a new unit of production/cash.
        output=min(1.,group.power/max(1.,sum(s.factories-s.pending for s in group.sites)))
        amt=min(self.w.nations[self.host].gold,.32*output*self.share)
        total=sum(n.gold for n in self.w.nations)
        self.w.nations[self.host].gold-=amt;self.w.nations[0].gold+=amt
        assert abs(sum(n.gold for n in self.w.nations)-total)<1e-7
        self.stats['royalties']+=amt;self.stats['productive_project_turns']+=int(output>.1)

def case(seed,project,share,scarce,cancel):
    c=CivilConfig(actors=3,width=3,frontier=True,topology='continental',seed=seed,rounds=14,pact=False,war=False,market_model='hybrid')
    w=E.make_world(erules(c));s=Concession(c,w,1,share,8 if cancel else 0);s.units=[];s.sync_forces()
    for t in w.sites:
        t.geology['food']=2.6;t.geology['ore']=2.6;t.geology['oil']=.10 if t.owner==0 and scarce else 2.8
        t.extraction={p:.8 for p in GOODS}
    s.negotiate=lambda *args:None
    # Equal paid construction order; refusal falls back to domestic factory,
    # rather than silently spending a rejected deal.
    accepted=project=='foreign' and share<=.65
    def script(sys,i,e,r):
        if i!=0:return []
        if r==1:return [Action(20,3,.8,'concession' if accepted else 'industry',w.nations[1 if accepted else 0].capital)]
        return [Action(v,cost,cash,k,t,p) for v,cost,cash,t,k,p in E.candidates(w,w.nations[i],e,r) if k in ('industry','extract','link','warehouse')]
    s.script=script
    x=run(c,w=w,s=s,trace=True)
    return dict(seed=seed,project=project,share=share,scarce=scarce,cancel=cancel,accepted=accepted,
        royalty=s.stats['royalties'],productive_turns=s.stats['productive_project_turns'],
        investor_standing=x['scores'][0],host_standing=x['scores'][1],investor_gold=w.nations[0].gold,host_gold=w.nations[1].gold,
        investor_output=sum(h['powers'][0] for h in x['history']),host_output=sum(h['powers'][1] for h in x['history']))
def main():
    rows=[case(*x) for x in product(range(69500,69508),('domestic','foreign'),(.25,.60,.85),(False,True),(False,True))]
    write('concessions_raw.csv',rows);out=[]
    for p,s,k,c in product(('domestic','foreign'),(.25,.60,.85),(False,True),(False,True)):
        xs=[x for x in rows if (x['project'],x['share'],x['scarce'],x['cancel'])==(p,s,k,c)]
        out.append(dict(project=p,share=s,scarce=k,cancel=c,games=len(xs),**{key:round(mean(x[key] for x in xs),4) for key in ('accepted','royalty','productive_turns','investor_standing','host_standing','investor_gold','host_gold','investor_output','host_output')}))
    write('concessions_summary.csv',out);print(len(rows),'investment scenarios')
if __name__=='__main__':main()

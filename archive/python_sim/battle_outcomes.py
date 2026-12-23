import json,sys,os,collections
sys.path.insert(0,'/home/claude/kleinstaaten'); os.chdir('/home/claude/kleinstaaten')
import sim8
n=int(sys.argv[1]); seats=int(sys.argv[2]); pf=sys.argv[3]; extra=json.loads(sys.argv[4]) if len(sys.argv)>4 else {}
p=json.load(open('v7final_0.json'))['params']; p.update(json.load(open(pf))); p['n_seats']=seats; p.update(extra)
C=collections.defaultdict(collections.Counter); SURV=collections.defaultdict(list)
orig=sim8.Game8.run_battle3
def rb(self, att, darmy, dunits, r, edge, fort, ag, dg, am, dm):
    terr=sim8._B3.terrain_of(r)
    if fort and terr=='open': terr='fort'
    kind=('army' if darmy else 'garrison')
    n0=len(dunits)
    out=orig(self, att, darmy, dunits, r, edge, fort, ag, dg, am, dm)
    alive=sum(1 for u in dunits if u['hp']>1.0)
    key=terr if terr in ('fort','city') else 'field'
    C[(key,kind)][out]+=1
    SURV[(key,kind)].append(alive/max(1,n0))
    return out
sim8.Game8.run_battle3=rb
for i in range(n):
    g=sim8.Game8(9000+i,p); g.run()
for k in sorted(C):
    tot=sum(C[k].values()); s=SURV[k]
    held=C[k]['Held']+C[k]['Stalemate']; withdrew=C[k]['Repulse']
    print(k, 'n/game', round(tot/n,1), 'held', round(held/tot,2), 'withdrew', round(withdrew/tot,2), 'beaten', round((C[k]['Rout']+C[k]['Collapse']+C[k].get('Walkover',0))/tot,2),
          'avg survivors', round(sum(s)/len(s),2), 'survive>=half', round(sum(1 for x in s if x>=0.5)/len(s),2), dict(C[k]))

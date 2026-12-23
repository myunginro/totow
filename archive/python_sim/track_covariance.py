import json,sys,os,collections,statistics,math
sys.path.insert(0,'/home/claude/kleinstaaten'); os.chdir('/home/claude/kleinstaaten')
import sim8
n=int(sys.argv[1]); seats=int(sys.argv[2]); seed0=int(sys.argv[3]); pf=sys.argv[4]; extra=json.loads(sys.argv[5]) if len(sys.argv)>5 else {}
p=json.load(open('v7final_0.json'))['params']; p.update(json.load(open(pf))); p['n_seats']=seats; p.update(extra)
rows=[]
for i in range(n):
    g=sim8.Game8(seed0+i,p); g.run()
    rank=sorted(g.players,key=lambda q:(q.vp,len(g.owned(q.pid))),reverse=True)
    for q in g.players:
        own=g.owned(q.pid); es=g.est_set(q)
        d={t:g.track(q.pid,t) for t in sim8.TRACKS}
        for k2,v2 in q.vp_src.items(): d['src_'+k2]=v2
        d.update(regions=len(own), tiers=sum(r['level']-1 for r in own), imps=sum(len(r['imps']) for r in own),
          nodes=len(getattr(q,'nodes_taken',[])), cities=sum(1 for r in own if 'City' in r['imps']), wonders=len(getattr(q,'wonders',[])),
          routes=len(getattr(q,'routes_v3',{})), content=sum(1 for e in es if q.est.get(e,0)>=1), estmood=sum(q.est.get(e,0) for e in es),
          rel6=sum(1 for x in range(g.n) if x!=q.pid and g.get_rel(q.pid,x)>=6), cs7=sum(1 for k in g.world['minors'] if g.npc_alive(k) and g.get_rel(q.pid,k)>=7),
          relics=len(q.relics), gold=q.gold, prestige=q.prestige, disc=q.discovery, win=int(q is rank[0]), vp=q.vp)
        rows.append(d)
json.dump(rows,open(f'/tmp/cov_{seats}_{seed0}.json','w'))

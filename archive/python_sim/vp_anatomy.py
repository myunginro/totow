import json,sys,os,collections,statistics
sys.path.insert(0,'/home/claude/kleinstaaten'); os.chdir('/home/claude/kleinstaaten')
import sim8
n=int(sys.argv[1]); seats=int(sys.argv[2]); seed0=int(sys.argv[3])
p=json.load(open('v7final_0.json'))['params']; p.update(json.load(open('v3q_params.json'))); p['n_seats']=seats
TR=sim8.TRACKS
fin=collections.defaultdict(list); finwin=collections.defaultdict(list); fintop=collections.defaultdict(list)
diet=collections.defaultdict(list); diettop=collections.defaultdict(list); dietcount=collections.Counter()
src=collections.defaultdict(list); srcwin=collections.defaultdict(list); vp=[]; vpw=[]; rounds=[]
orig=sim8.Game8.score
def sc(self, tracks, final=False):
    for t in tracks:
        vals=[self.track(q,t) for q in range(self.n)]
        if final:
            fin[t]+=vals; fintop[t].append(max(vals))
        else:
            diet[t]+= vals; diettop[t].append(max(vals)); dietcount[t]+=1
    return orig(self, tracks, final)
sim8.Game8.score=sc
for i in range(n):
    g=sim8.Game8(seed0+i,p)
    g.run()
    rank=sorted(g.players,key=lambda q:(q.vp,len(g.owned(q.pid))),reverse=True)
    w=rank[0]
    for q in g.players:
        vp.append(q.vp)
        for k in set(list(q.vp_src.keys())+['Dominion','Progress','Wealth','Prestige','Accord','Discovery','Quests','Agenda','Public','Relics','Wonders','Emperor','Topple']):
            src[k].append(q.vp_src.get(k,0))
    vpw.append(w.vp); rounds.append(g.turn)
    for k in set(list(w.vp_src.keys())+list(src.keys())):
        srcwin[k].append(w.vp_src.get(k,0))
    for t in TR: finwin[t].append(g.track(w.pid,t))
m=lambda x: round(statistics.mean(x),2) if x else 0
out=dict(seats=seats,games=n,rounds=m(rounds),vp_avg=m(vp),vp_win=m(vpw),
 track={t:dict(final_avg=m(fin[t]),final_top=m(fintop[t]),final_winner=m(finwin[t]),diet_avg=m(diet[t]),diet_top=m(diettop[t]),diets_per_game=round(dietcount[t]/n,2)) for t in TR},
 src={k:(m(src[k]),m(srcwin[k])) for k in sorted(src)})
print(json.dumps(out))

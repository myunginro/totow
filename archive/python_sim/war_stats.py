import json,sys,os,collections,statistics as st
sys.path.insert(0,'/home/claude/kleinstaaten'); os.chdir('/home/claude/kleinstaaten')
import sim8
params=json.load(open('v7final_0.json'))['params']; params.update(json.load(open(os.environ.get('PF','v3g_params.json')))); params.update(n_seats=int(sys.argv[1]))
N=int(sys.argv[2])
B=[]; peak=[]; armies_n=[]; units_raised=collections.Counter()
orig=sim8.Game8.fight_table
def ft(self, att, rname):
    r=self.R[rname]; darmy, militia=self.defenders(rname)
    dl=list(darmy['units']) if darmy else [dict(t=u,hp=10.0) for u in (militia or [])]
    a0=len(att['units']); ahp0=sum(u['hp'] for u in att['units']); d0=len(dl); do=r['owner']
    res=orig(self, att, rname)
    if res=='Walkover': return res
    a1=len(att['units']); ahp1=sum(u['hp'] for u in att['units']); d1=len(darmy['units']) if darmy else None
    kind='pvp' if (do is not None and do>=0 and att['owner']>=0) else ('vs_gp' if r['npc'] in self.world['gps'] else ('vs_cs' if do is None and r['kind']=='kingdom' else ('gp_att' if att['owner']<0 else 'vs_neutral')))
    full = do is not None and do>=0 and att['owner']>=0 and self.at_war(att['owner'],do) and self.wars[self.key(att['owner'],do)]['kind']=='full'
    B.append(dict(kind=kind, full=full, a=a0, d=d0, alost=(ahp0-ahp1)/10, dlost=(d0-d1) if d1 is not None else None, res=res, turn=self.turn))
    return res
sim8.Game8.fight_table=ft
orun=sim8.Game8.run
def run(self):
    self._peak=collections.Counter()
    r=orun(self)
    return r
sim8.Game8.run=run
oup=sim8.Game8.upkeep
def up(self,p):
    tot=sum(len(a['units']) for a in self.armies_of(p.pid)); 
    if not hasattr(self,'_peak'): self._peak=collections.Counter()
    self._peak[p.pid]=max(self._peak[p.pid],tot); armies_n.append((len(self.armies_of(p.pid)), tot))
    return oup(self,p)
sim8.Game8.upkeep=up
G=[]
for i in range(N):
    g=sim8.Game8(50000+i, params); g.run(); peak.extend(g._peak.values())
    G.append(g.stats)
n=N; seats=params['n_seats']
print(f'== {seats} seats, {N} games')
ks=collections.Counter(b['kind'] for b in B)
print('battles per game by kind:', {k:round(v/n,1) for k,v in ks.items()}, 'total', round(len(B)/n,1))
pvp=[b for b in B if b['kind']=='pvp']
for lab,sub in [('pvp skirmish (dispute)',[b for b in pvp if not b['full']]),('pvp full war',[b for b in pvp if b['full']]),('vs city-state',[b for b in B if b['kind']=='vs_cs']),('great power attacks',[b for b in B if b['kind']=='gp_att'])]:
    if not sub: continue
    dl=[b['dlost'] for b in sub if b['dlost'] is not None]
    print(f"{lab:24s} n/game {len(sub)/n:5.1f}  attacker units {st.mean(b['a'] for b in sub):4.1f} (max {max(b['a'] for b in sub)})  defender {st.mean(b['d'] for b in sub):4.1f}  att lost (unit-equivalents) {st.mean(b['alost'] for b in sub):3.1f}  def lost {st.mean(dl) if dl else 0:3.1f}  results {dict(collections.Counter(b['res'] for b in sub).most_common(4))}")
print('player total units: mean', round(st.mean(t for _,t in armies_n),1), ' peak per player per game: mean', round(st.mean(peak),1), 'max', max(peak))
print('armies per player: mean', round(st.mean(a for a,_ in armies_n),2))
tot_units=sum(s['units_'+u] for s in G for u in ['Levy','Conscripts','Uhlans','Cuirassiers','Artillery','Grenadiers','Landship','Jager'] )/n
print('units raised per game', round(tot_units,1), ' per player', round(tot_units/seats,1))
for k in ['desertions','topples','pvp_captures','cs_conquests','full_wars','disputes']:
    print(k, round(sum(s[k] for s in G)/n,2))

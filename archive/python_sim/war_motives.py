import json,sys,os,collections
sys.path.insert(0,'/home/claude/kleinstaaten'); os.chdir('/home/claude/kleinstaaten')
import sim8
params=json.load(open('v7final_0.json'))['params']; params.update(json.load(open(os.environ.get('PF','v3g_params.json')))); params.update(n_seats=6)
W=[]; C=collections.Counter()
orig=sim8.Game8.start_war
def sw(self,p,q,rname):
    r=self.R[rname]
    a=[x for x in self.armies_of(p.pid) if x['units']]
    s=max((self.army_strength(x) for x in a), default=0); ds=self.def_strength(rname)
    lead=max(range(self.n),key=lambda i:self.players[i].vp)
    claim=any(v[0]==q and v[1]>=self.turn for v in getattr(p,'claims',{}).values()) or getattr(p,'claims_on',{}).get(q,-1)>=self.turn
    W.append(dict(focus=p.focus, quest=bool(p.qflags & {'battle','conquer','regions'}), ratio=s/max(0.5,ds), rel=self.get_rel(p.pid,q), leader=(q==lead), claim=claim,
                  tag=r['tag'], level=r['level'], turn=self.turn, trade_tgt=(p.focus=='trade' and r['tag'] in ('Mercantile','Maritime'))))
    return orig(self,p,q,rname)
sim8.Game8.start_war=sw
for i in range(60): sim8.Game8(70000+i, params).run()
n=len(W); print('war starts per game', round(n/60,1))
def pct(f): return round(100*sum(1 for w in W if f(w))/n)
print('by attacker strategy %:', {k:round(100*v/n) for k,v in collections.Counter(w['focus'] for w in W).items()})
print('target defenders weak (attacker >=2x stronger) %', pct(lambda w:w['ratio']>=2), ' | >=3x', pct(lambda w:w['ratio']>=3))
print('attacker had a conquest/battle quest %', pct(lambda w:w['quest']))
print('target was the VP leader %', pct(lambda w:w['leader']))
print('attacker held a claim or Dynastic Claim %', pct(lambda w:w['claim']))
print('trade bot grabbing a trade region %', pct(lambda w:w['trade_tgt']))
print('relation at start:', dict(sorted(collections.Counter(min(9,w['rel']) for w in W).items())))
print('by phase (rounds 1-6/7-13/14+) %', pct(lambda w:w['turn']<=6), pct(lambda w:7<=w['turn']<=13), pct(lambda w:w['turn']>=14))

"""All comparisons are paired synthetic trials; sample sizes are campaigns, not independent humans."""
import csv,gzip,json,statistics as S
from collections import defaultdict,Counter
from pathlib import Path
from itertools import combinations
R=Path(__file__).parent
MODES=('G','V_plan','fresh3')
def read(stage):return list(csv.DictReader(gzip.open(R/(stage+'_actors.csv.gz'),'rt')))
def avg(a,k):return S.mean(float(x[k]) for x in a)
def groups(rows,keys):
 d=defaultdict(list)
 for x in rows:d[tuple(x[k] for k in keys)].append(x)
 return d
def save(name,rows):
 if not rows:return
 with open(R/(name+'.csv'),'w',newline='') as f:
  w=csv.DictWriter(f,fieldnames=list(rows[0]));w.writeheader();w.writerows(rows)
def tv(a,b,k):
 x=json.loads(a[k]);y=json.loads(b[k]);sa=sum(x.values());sb=sum(y.values())
 if not sa or not sb:return float(bool(sa or sb))
 return .5*sum(abs(x.get(z,0)/sa-y.get(z,0)/sb) for z in x.keys()|y.keys())
def jd(a,b):
 x=set(json.loads(a['ownership']));y=set(json.loads(b['ownership']))
 return len(x^y)/max(1,len(x|y))
def dif(a,b):
 return dict(score=float(b['score'])-float(a['score']),power=float(b['power'])-float(a['power']),readiness=float(b['readiness'])-float(a['readiness']),
             oil=float(b['short_oil'])-float(a['short_oil']),order_tv=tv(a,b,'orders_json'),recipe_tv=tv(a,b,'recipes_json'),territory=jd(a,b),
             used=float(b['used'])-float(a['used']),rd=float(b['rd'])-float(a['rd']))
def summarize(name,rows,keys):
 out=[]
 for k,v in sorted(groups(rows,keys).items()):
  cols=['score','power','readiness','start_power','start_plants','start_short_oil','short_oil','short_food','short_ore','imports','exports','used','installs','rd','temp_near','menu','portfolio_family_share','partner_count','trade_concentration','cap_error','stock_error']
  out.append(dict(zip(keys,k))|{'n':len(v)}|{p:round(avg(v,p),5) for p in cols})
 save(name,out);return out
def pair_summary(name,rows,keys):
 out=[]
 for k,v in sorted(groups(rows,keys).items()):
  fields=[p for p in v[0] if isinstance(v[0][p],(int,float)) and p not in ('seed','actor')]
  out.append(dict(zip(keys,k))|{'n':len(v)}|{p:round(avg(v,p),5) for p in fields}|{'score_positive':sum(x['score']>0 for x in v)})
 save(name,out)
def main():
 for stage in ('matrix','portfolio','stress','mixed','holdout','rules','refine','viable','viable_holdout','priorities'):
  if not (R/(stage+'_actors.csv.gz')).exists():continue
  r=read(stage)
  print(stage,len(r), 'cap max',max(float(x['cap_error']) for x in r),'stock max',max(float(x['stock_error']) for x in r))
  summarize(stage+'_summary',r,('mode','asym','shock'))
  summarize(stage+'_nation_summary',r,('mode','asym','nation'))
 # Within-mode asymmetry effects, same seat / seed / map
 for stage in ('matrix','refine','viable'):
  if not (R/(stage+'_actors.csv.gz')).exists():continue
  r=read(stage);pairs=[]
  for (seed,map,mode,i),v in groups(r,('seed','map','mode','actor')).items():
   d={x['asym']:x for x in v}
   for k,b in d.items():
    base='physical' if k=='heritage' else 'mild' if k=='mild_heritage' else 'focused' if k=='focused_recipe' else 'balanced'
    if k!=base and base in d:
     a=d[base];pairs.append(dict(seed=int(seed),map=map,mode=mode,actor=int(i),nation=a['nation'],contrast=k+' vs '+base)|dif(a,b))
  save(stage+'_paired',pairs);pair_summary(stage+'_paired_summary',pairs,('mode','contrast','nation'))
 # Actor0 only offer RNG or directive change. Rivals are not independent.
 r=read('portfolio');pairs=[]
 for (seed,mode,i),v in groups(r,('seed','mode','actor')).items():
  d={(x['directive'] if i=='0' else x['profile'],x['salt']):x for x in v} if i=='0' else {}
  if i!='0':continue
  for p in {x[0] for x in d}:
   if (p,'0') in d and (p,'1') in d:pairs.append(dict(seed=int(seed),mode=mode,actor=int(i),cause='offer_salt',directive=p)|dif(d[p,'0'],d[p,'1']))
  for salt in ('0','1'):
   if ('supply',salt) in d and ('network',salt) in d:pairs.append(dict(seed=int(seed),mode=mode,actor=int(i),cause='directive',directive='network vs supply')|dif(d['supply',salt],d['network',salt]))
 for x in pairs:x['score_swing']=abs(x['score'])
 save('portfolio_paired',pairs);pair_summary('portfolio_paired_summary',pairs,('mode','cause'))
 # Deliberate strategy in a matched asymmetric opening; only actor0 policy changes.
 if (R/'priorities_actors.csv.gz').exists():
  r=read('priorities');pairs=[]
  for (seed,mode,i),v in groups(r,('seed','mode','actor')).items():
   d={x['profile']:x for x in v}
   for p in ('security','commerce'):
    a,b=d['balanced'],d[p];pairs.append(dict(seed=int(seed),mode=mode,actor=int(i),nation=a['nation'],profile=p,focal='yes' if i=='0' else 'no')|dif(a,b))
  save('priorities_paired',pairs);pair_summary('priorities_paired_summary',pairs,('mode','focal','profile'))
 # Mixed architecture isolate seats via flip, aggregate actor-level differences
 r=read('mixed');pairs=[]
 for (seed,mp),rows in groups(r,('seed','map')).items():
  for a,b in combinations(MODES,2):
   v=[x for x in rows if {x['mode'],x['opp']}=={a,b}]
   if not v:continue
   scores=[]
   for actor,ar in groups(v,('actor',)).items():
    d={x['mode']:x for x in ar}
    if a in d and b in d:scores.append(float(d[a]['score'])-float(d[b]['score']))
   if scores:pairs.append(dict(seed=int(seed),mode=a,opp=b,score=S.mean(scores)))
 save('mixed_paired',pairs);pair_summary('mixed_paired_summary',pairs,('mode','opp'))
 # Disruption only actor0 matched, per national condition.
 r=read('stress');pairs=[]
 for (seed,mode),v in groups([x for x in r if x['actor']=='0'],('seed','mode')).items():
  d={x['shock']:x for x in v}
  for z in ('cut','damage'):
   a,b=d['none'],d[z];pairs.append(dict(seed=int(seed),mode=mode,nation=a['nation'],shock=z)|dif(a,b)|{'mid_power':float(b['mid_power'])-float(a['mid_power']),'pre_error':abs(float(b['pre'])-float(a['pre']))})
 save('stress_paired',pairs);pair_summary('stress_paired_summary',pairs,('mode','shock'))
if __name__=='__main__':main()

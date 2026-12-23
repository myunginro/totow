import json,ast,subprocess,sys
pf='/home/claude/kleinstaaten/v3k_params.json'
d=json.load(open(pf)); fm=d.get('fac_mult',{})
tot={}
for f in sys.argv[1:]:
  for l in open(f):
    if l.startswith('win_by_civ'):
      for k,v in ast.literal_eval(l[11:]).items(): tot[k]=tot.get(k,0)+v/len(sys.argv[1:])
for k,v in tot.items():
  fm[k]=round(fm.get(k,1.0)*min(1.5,max(0.7,(0.25/max(v,0.03))**0.5)),3)
d['fac_mult']=fm; json.dump(d,open(pf,'w')); print(fm)

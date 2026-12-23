import ast,sys,collections
W=collections.Counter();N=collections.Counter();F=collections.Counter();FN=0
for f in sys.argv[1:]:
  L=open(f).read().splitlines()
  n=int([l for l in L if l.startswith('games')][0].split()[1]) if any(l.startswith('games') for l in L) else 100
  for l in L:
    if l.startswith('win_by_civ'):
      for k,v in ast.literal_eval(l[11:]).items(): W[k]+=v*n; N[k]+=n
    if l.startswith('win_by_focus'):
      for k,v in ast.literal_eval(l[13:]).items(): F[k]+=v*n
  FN+=n
print('civ',sorted(((k,round(W[k]/N[k],2)) for k in W),key=lambda x:-x[1]))
print('focus',{k:round(v/FN,2) for k,v in F.items()})

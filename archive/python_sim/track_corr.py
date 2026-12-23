import json,glob,sys,math
rows=[]
for f in sys.argv[1:]: rows+=json.load(open(f))
def corr(a,b):
    xs=[r[a] for r in rows]; ys=[r[b] for r in rows]
    mx=sum(xs)/len(xs); my=sum(ys)/len(ys)
    sx=math.sqrt(sum((x-mx)**2 for x in xs)); sy=math.sqrt(sum((y-my)**2 for y in ys))
    return sum((x-mx)*(y-my) for x,y in zip(xs,ys))/(sx*sy) if sx and sy else 0
import os; T=os.environ.get('TR','Dominion,Progress,Wealth,Prestige,Accord,Discovery').split(',')
print('n',len(rows))
print('track x track'); 
for a in T: print(a.ljust(10),' '.join(f'{corr(a,b):+.2f}' for b in T))
F=['regions','tiers','imps','nodes','cities','wonders','routes','content','estmood','rel6','cs7','relics','gold','prestige','disc','win','vp']
print('feature x track (+win)')
for f in F: print(f.ljust(9),' '.join(f'{corr(f,b):+.2f}' for b in T+['win']))

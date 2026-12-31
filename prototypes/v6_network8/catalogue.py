"""Catalogue structure ablation. Core removes advanced engineering designs;
public gives knowledge, not assets, of the already-eligible nine facilities.
No change to cost, prerequisites, project time, operation or cash.
"""
from prepared import *
class Core(PreparedLab):
    def catalog(self,i):return super().catalog(i)&set(range(13))
    def options_facilities(self,i,e,r):return []
class PublicEngineering(PreparedLab):
    def __init__(self,*a,**kw):
        super().__init__(*a,**kw)
        for i in range(self.c.actors):
            self.known[i].update(k for k in self.catalog(i) if 13<=k<=21)
if __name__=='__main__':
    import prepared
    batch=sys.argv[1];prepared.PreparedLab={'core':Core,'public':PublicEngineering}[batch]
    js=[(seed,mp,m,v,'depot','none','A') for seed,mp in MAPS[1:3] for m in 'AB' for v in 'LMN']
    with (Path(__file__).parent/(batch+'.jsonl')).open('w') as f,ProcessPoolExecutor(max_workers=6) as pool:
        for i,x in enumerate(pool.map(prepared.campaign,js),1):
            f.write(json.dumps(x)+'\n');f.flush();print(i,len(js),x['job'],len(x['specials']),sum(d['kind']=='facility' for d in x['decisions']),flush=True)

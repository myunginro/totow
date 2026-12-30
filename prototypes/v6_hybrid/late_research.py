"""Audit and bounded repair of inherited heuristic late-R&D exclusion."""
from hybrid_lab import *
from concurrent.futures import ProcessPoolExecutor
from itertools import product
import json
class Late(HybridLab):
    def candidates_for_rd(self,i,raw,e,r):
        out=super().candidates_for_rd(i,raw,e,r)
        ru=self.rule(i);cap=self.w.nations[i].capital
        if r<=self.c.rounds-ru.rd_time-3 or r+ru.rd_time-1>=self.c.rounds or any(j.research for j in self.jobs[i]) or cap not in e['keys'] or self.w.sites[cap].owner!=i or not E.active(self.w.sites[cap]):return out
        for k in sorted(self.catalog(i)-self.known[i]):
            if k<len(BASE):val=.8+.60*self.offer_value(i,k,raw,e)+ru.rd_bias
            else:
                opts=[x for x,z,_ in self.options_facilities(i,e,r) if z==k]
                val=.35+.48*max((self.details.get((i,x.target,x.item),(0,0,''))[0] for x in opts),default=0.)+.15*min(3,len({x.target for x in opts}),max(0,(self.c.rounds-r)/5))
            a=Action(val,ru.rd_cost,.7,'research-cap',cap,str(k))
            out.append((a,k))
            if self.modes[i]=='B' and k in self.missions[i]:out.append((Sprint(**vars(replace(a,cash=a.cash+.5))),k))
        return out
def one(job):
    seed,mp,mode,shock=job
    s=build(seed,mp,[mode,'G','G','G'],seed%4,shock,cls=Late)
    h,s,_=run_reference(s.c,s.w,s);z=result(s,h)
    o=[x for x in z['options'] if x['i']==0];d=[x for x in z['decisions'] if x['i']==0]
    return dict(job=job,score=z['scores'][0],power=z['power'][0],special=sum(x['special'] for x in d),rd=sum(x['rd'] for x in d),late_rd=sum(x['rd'] and x['r']>11 for x in d),offers=sum(x['offered'] for x in o),legal=sum(x['legal'] for x in o),affordable=sum(x['affordable'] for x in o),cap=z['cap_error'],stock=z['stock_error'])
if __name__=='__main__':
    js=list(product((551,552),('developed','island_asym'),('G','A','B'),('none','damage')))
    with ProcessPoolExecutor(max_workers=4) as p:rows=list(p.map(one,js))
    (ROOT/'late_research.json').write_text(json.dumps(rows,indent=1));print('completed',len(rows),'B specials',sum(x['special'] for x in rows if x['job'][2]=='B'))

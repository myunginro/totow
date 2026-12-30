from probes import *
class ScopeExec(CapAware):
    """Grant known oilfield only in this fixture, not in a campaign."""
    def __init__(self,*a,**kw):
        super().__init__(*a,**kw);self.known[0].add(9);self.target=None;self.before=None;self.at3=None
    def phase_metrics(self,i,e,r,raw,v,wallet,cash,reserved,eligible):
        super().phase_metrics(i,e,r,raw,v,wallet,cash,reserved,eligible)
        if i!=0:return
        if r==1:
            a,k,rd=next((a,k,rd) for a,k,rd in v if k==9 and a.kind=='extract' and abs(self.w.sites[a.target].extraction['oil']-.6)<EPS and wallet.quote(sector(a,self),a.cost/self.duration(a,self.rule(i),False,k)) is not None)
            self.target=a.target;self.before=self.w.sites[a.target].extraction['oil'];v[:]=[(replace(a,value=1000),k,rd)]
        if r==3:self.at3=self.w.sites[self.target].extraction['oil']
if __name__=='__main__':
    s=build(544,'developed',['G','G','G','G'],0,'none',cls=ScopeExec)
    h,s,_=run_reference(s.c,s.w,s);z=result(s,h)
    assert s.at3==1
    (ROOT/'scope_execution.json').write_text(json.dumps(dict(site=s.target,before=s.before,at3=s.at3,ledger=[z['cap_error'],z['stock_error']],selected=[x for x in z['decisions'] if x['i']==0 and x['r']<=2])))

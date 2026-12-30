import unittest,json
from accords import *
class Test(unittest.TestCase):
 def fixture(self,cls=Candidate,**kw):
  s=build(542,'developed',['A']*4,2,'none',cls=cls,rounds=26,**kw)
  s.tick(1)
  with s.economic_access():e=E.economic(s.w,1,False,s)
  return s,e
 def test_unified_subtypes(self):
  s,e=self.fixture();raw=s.raw(0,e,1)
  for r in (2,5,8):s.refresh(0,raw,e,r)
  self.assertEqual(len(s.missions[0]),2);self.assertEqual(len(s.sprints[0]),1)
  self.assertTrue(s.sprints[0].isdisjoint(s.temp[0]))
  k=next(iter(s.sprints[0]));s.carry[0]=k
  s.refresh(0,raw,e,9)
  self.assertEqual(s.missions[0],{k});self.assertEqual(s.sprints[0],{k});self.assertFalse(s.temp[0])
  rd=s.candidates_for_rd(0,raw,e,9)
  a=next(x for x,z in rd if z==k and isinstance(x,Sprint));b=next(x for x,z in rd if z==k and not isinstance(x,Sprint))
  self.assertEqual(a.cost,b.cost);self.assertAlmostEqual(a.cash-b.cash,.5)
  s.carry[0]=None;s.refresh(0,raw,e,10);self.assertFalse(s.missions[0])
 def test_roster_replacement(self):
  s,e=self.fixture();u=next(x for x in s.alive(0) if x.domain=='land')
  before={k:v for k,v in s.comp(u).items()};initial=u.size
  u.size*=.6;s.reconcile(u)
  after=s.comp(u)
  self.assertLess(after['rifle']/before['rifle'],after['artillery']/before['artillery'])
  self.assertAlmostEqual(sum(x.strength for x in s.elements[u.id]),u.size)
  u.size+=.3;s.reconcile(u);self.assertAlmostEqual(sum(x.strength for x in s.elements[u.id]),initial*.6+.3)
  self.assertLess(s.roster_audit(),1e-6);u.size=.1;s.roster_audit();self.assertEqual(u.size,0.)
 def test_no_unilateral_compact(self):
  s,e=self.fixture(CompactCandidate)
  t=Compact(0,1,'oil',.4,1.2)
  before=(dict(s.pacts),len(s.contracts))
  self.assertFalse(s.bind_compact(1,e,t,{0:{t}}));self.assertEqual(before,(dict(s.pacts),len(s.contracts)))
 def test_mutual_contract(self):
  s,e=self.fixture()
  # Find actual physical source with preview surplus/exports and route.
  rt=E.Routing(s.w,e['groups'],e['keys']);terms=[]
  for src,g in e['groups'].items():
   for dst,b in e['groups'].items():
    if src[0]==dst[0] or not s.route_quotes(rt,src,dst,1):continue
    for p in GOODS:
     supply=g.supply[p]+g.exported[p]
     if supply>.1:terms.append(FirmTerm(src[0],dst[0],p,.08,1.2))
  self.assertTrue(terms);t=terms[0]
  s.bind_firm(1,e,[t],{t.seller:{t}});self.assertFalse(s.contracts)
  s.bind_firm(1,e,[t],{t.seller:{t},t.buyer:{t}});self.assertEqual(len(s.contracts),1)
  s.bind_firm(1,e,[t],{t.seller:{t},t.buyer:{t}});self.assertEqual(len(s.contracts),1)
 def test_data(self):
  p=Path(__file__).parent
  for f,n in (('loop.jsonl',32),('candidates.jsonl',32),('choices.jsonl',48),('accords.jsonl',16)):
   rows=list(map(json.loads,(p/f).read_text().splitlines()));self.assertEqual(len(rows),n)
   for x in rows:
    self.assertLess(max(x['cap_error'],x['stock_error'],x.get('roster_error',0)),1e-6)
    for c in x.get('contracts',[]):self.assertLessEqual(c['delivered'],c['promised']+1e-6)
    for a in x.get('subtypes',[]):self.assertTrue(set(a['contract']).isdisjoint(a['sprint']));self.assertLessEqual(len(a['contract'])+len(a['sprint']),2)
  rows=list(map(json.loads,(p/'choices.jsonl').read_text().splitlines()))
  base={(tuple(x['job'][:3]),x['job'][4],x['job'][5]):x for x in rows if x['job'][3]=='baseline'}
  for x in rows:
   self.assertEqual(x['history'][:11],base[(tuple(x['job'][:3]),x['job'][4],x['job'][5])]['history'][:11])
if __name__=='__main__':unittest.main()

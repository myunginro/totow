import unittest,json
from types import SimpleNamespace
from pilot import *
class Test(unittest.TestCase):
 def test_collective(self):
  c=SimpleNamespace(crisis_checks=2,earliest_crisis=3,crisis_window=4,rounds=10)
  s=SimpleNamespace(qualification={0:{k:k=='industrial' for k in ROUTES},1:{k:False for k in ROUTES}})
  q=Collective(c);q.checkpoint(s,{},1);q.checkpoint(s,{},2);q.checkpoint(s,{},3)
  self.assertEqual(q.start,0)
  s.qualification[1]['military']=True
  q.checkpoint(s,{},4);self.assertEqual(q.start,0);q.checkpoint(s,{},5)
  self.assertEqual((q.start,q.end),(5,9));s.qualification[0]['industrial']=False
  q.checkpoint(s,{},6);self.assertEqual((q.start,q.end),(5,9))
 def test_fallback(self):
  c=SimpleNamespace(crisis_checks=2,earliest_crisis=3,crisis_window=4,rounds=10)
  q=Collective(c);q.checkpoint(SimpleNamespace(qualification={}),{},6);self.assertEqual((q.start,q.end),(6,10))
 def test_evidence(self):
  rows=[json.loads(x) for x in (ROOT/'pilot.jsonl').read_text().splitlines()]
  self.assertEqual(len(rows),30);self.assertEqual(len({tuple(x['job']) for x in rows}),30)
  for x in rows:
   self.assertLess(max(x['cap_error'],x['stock_error']),1e-6)
   self.assertEqual(x['final_round'],len(x['facts']))
   for i,f in enumerate(x['facts']):
    for j,q in enumerate(f['actors']):
     self.assertAlmostEqual(q['sustained'],min(q['current'],mean(y['actors'][j]['current'] for y in x['facts'][max(0,i-2):i+1])))
  b={tuple(x['job'][:3]):x for x in rows if x['job'][3:]==['current','fixed']}
  pressure=json.loads((ROOT/'pressure.json').read_text())
  self.assertEqual(len(pressure),8)
  for x in pressure:
   self.assertEqual(x['history'][:16],b[tuple(x['job'][:3])]['history'][:16])
   self.assertLess(max(x['cap_error'],x['stock_error']),1e-6)
if __name__=='__main__':unittest.main()

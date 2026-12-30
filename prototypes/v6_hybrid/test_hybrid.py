import unittest,json
from hybrid_lab import *
from probes import CapAware
from live import Live
class Tests(unittest.TestCase):
    def fixture(self,mode='A',cls=HybridLab):
        s=build(542,'developed',[mode,'G','G','G'],2,'none',cls=cls)
        s.tick(1);e=E.economic(s.w,1,False,s);raw=s.raw(0,e,1)
        return s,e,raw
    def test_proactive_known(self):
        s,e,raw=self.fixture();s.known[0].add(3)
        v=s.variants(0,raw,e,1,s.known[0]);self.assertTrue(any(a.kind=='retrofit' and k==3 for a,k,rd in v))
    def test_scope(self):
        s,e,raw=self.fixture(cls=CapAware)
        v=s.variants(0,raw,e,1,{8,9,10})
        a,k,rd=next((a,k,rd) for a,k,rd in v if a.kind=='extract' and k in (8,9,10))
        self.assertGreater(s.w.sites[a.target].extraction[a.item],.4)
        self.assertLess(s.w.sites[a.target].extraction[a.item],.7)
    def test_cadence_and_carry(self):
        s,e,raw=self.fixture()
        s.refresh(0,raw,e,1);self.assertFalse(s.missions[0])
        s.refresh(0,raw,e,2);self.assertEqual(len(s.missions[0]),2)
        k=min(s.missions[0]);s.carry[0]=k;s.refresh(0,raw,e,3);self.assertEqual(s.missions[0],{k})
        s.carry[0]=None;s.refresh(0,raw,e,4);self.assertFalse(s.missions[0])
        s.refresh(0,raw,e,5);self.assertEqual(len(s.missions[0]),2)
    def test_b_mission_not_project(self):
        s,e,raw=self.fixture('B');s.refresh(0,raw,e,2)
        self.assertTrue(s.missions[0]);self.assertFalse(s.temp[0])
        r=s.candidates_for_rd(0,raw,e,2)
        for k in s.missions[0]:
            normal=next(a for a,z in r if z==k and not isinstance(a,Sprint))
            fast=next(a for a,z in r if z==k and isinstance(a,Sprint))
            self.assertEqual(normal.cost,fast.cost);self.assertAlmostEqual(fast.cash-normal.cash,.5)
            self.assertEqual(s.duration(normal,s.rule(0),True,k),2);self.assertEqual(s.duration(fast,s.rule(0),True,k),1)
    def test_matrix_integrity(self):
        rows=[json.loads(x) for x in (ROOT/'matrix.jsonl').read_text().splitlines()]
        self.assertEqual(len(rows),150)
        for x in rows:
            self.assertLess(x['cap'],1e-6);self.assertLess(x['stock'],1e-6)
            m=x['job'][2]
            if m in ('A','C'):self.assertEqual(x['legal'],x['offers'])
            if m=='G':self.assertEqual(x['offers'],0)
        for x in rows[:96]:
            if x['job'][2]=='B':
                g=next(y for y in rows[:96] if y['job'][:2]==x['job'][:2] and y['job'][2]=='G' and y['job'][3:]==x['job'][3:])
                self.assertEqual(x['score'],g['score'])
    def test_sprint_timing(self):
        rows=json.loads((ROOT/'probes.json').read_text())['sprint']
        self.assertFalse(rows[0]['probe'][1]['learned']);self.assertTrue(rows[1]['probe'][1]['learned'])
        self.assertGreater(rows[1]['probe'][1]['physical_candidates'],0)
if __name__=='__main__':unittest.main()

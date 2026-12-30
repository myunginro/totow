import unittest
import nations as N
from nations import *
class NationTests(unittest.TestCase):
    def fixture(self,variant):
        c=minimal_config(401,4,4,'corridor',True,tuple(ROLES[:4]),fixed=True)
        w=make_hex_world(c);N.nation_opening(c,w,1,variant)
        return c,w
    def test_conserved_redistribution(self):
        c,a=self.fixture('balanced');_,b=self.fixture('physical')
        for p in GOODS:self.assertAlmostEqual(sum(t.geology[p] for t in a.sites),sum(t.geology[p] for t in b.sites))
        self.assertEqual(sum(t.factories for t in a.sites),sum(t.factories for t in b.sites))
        self.assertAlmostEqual(sum(v for _,v in a.edges.values()),sum(v for _,v in b.edges.values()))
        self.assertTrue(all(b.sites[n.capital].factories>=1 for n in b.nations))
        self.assertTrue(all(t.factories==sum(t.recipes.values()) for t in b.sites))
    def test_focused_recipe_is_existing_asset_not_extra_work(self):
        _,a=self.fixture('focused');_,b=self.fixture('focused_recipe')
        self.assertEqual(sum(t.factories for t in a.sites),sum(t.factories for t in b.sites))
        for p in GOODS:self.assertAlmostEqual(sum(t.geology[p] for t in a.sites),sum(t.geology[p] for t in b.sites))
        self.assertEqual(sum(t.recipes.get('heavy',0) for t in b.sites),1)
        self.assertEqual(sum(t.recipes.get('heavy',0) for t in a.sites),0)
    def test_assignment_rotates(self):
        c,_=self.fixture('physical')
        self.assertEqual({N.assignment(c,r)[0] for r in range(4)},set(range(4)))
    def test_offer_bounds_and_heritage(self):
        for mode in ('G','V_plan','fresh3','open'):
            job=('test',402,'developed',mode,'',False,'physical','none',0,'balanced',9,False,2,'heritage','native')
            rows,case=N.run_one(job)
            for x in case['portfolio']:
                self.assertFalse(set(x['known'])&set(x['offers']))
                if mode=='G':self.assertFalse(x['offers'])
                if mode in ('V_plan','fresh3'):
                    self.assertLessEqual(len(x['offers']),3)
                    if x['carried'] is not None:self.assertIn(x['carried'],x['offers'])
                if mode=='V_plan':
                    self.assertLessEqual(len(x['deck']),6);self.assertTrue(set(x['offers'])<=set(x['deck']))
            self.assertTrue(all(x['start_known']==4 for x in rows))
            self.assertTrue(all(x['stock_error']<1e-6 and x['cap_error']<1e-6 for x in rows))
    def test_fresh_carry_once(self):
        job=('test',403,'developed','fresh3','',False,'physical','none',0,'balanced',12,False,3,'physical','native')
        _,case=N.run_one(job)
        for i in range(4):
            seq=[x for x in case['portfolio'] if x['i']==i]
            for a,b in zip(seq,seq[1:]):
                if b['carried'] is not None:
                    self.assertIn(b['carried'],a['offers']);self.assertNotEqual(b['carried'],a['carried'])
if __name__=='__main__':unittest.main()

import unittest
from finalists import *
from binding_probes import pair_probe,depot,kits
from shadow import case
class TestFinalists(unittest.TestCase):
    def test_real_shortage_extraction(self):
        z=pair_probe(301,'drilling');self.assertGreater(z['oil_prod'],0);self.assertLess(z['oil_short'],0);self.assertGreater(z['power'],0)
    def test_route_counterplay(self):
        for p in ('terminal','port'):
            z=pair_probe(301,p)
            self.assertIsNotNone(z);self.assertGreater(z['route_used'],0)
            self.assertAlmostEqual(z['cut_route_used'],0);self.assertAlmostEqual(z['cut_power'],0)
    def test_depot_after_disruption(self):
        a,b=depot(301,False),depot(301,True)
        self.assertGreater(b['held'],a['held']);self.assertLess(b['short'],a['short'])
    def test_kit_paid_capacity(self):
        a,b=kits(301,False),kits(301,True)
        self.assertLessEqual(b['paid'],1.+EPS);self.assertGreater(b['arms'],a['arms'])
        self.assertAlmostEqual(a['throughput'],b['throughput'])
    def test_shadow_restores_world(self):
        self.assertTrue(case(271,'corridor'))
    def test_catalogue_and_determinism(self):
        for mode in ('G','open'):
            args=('test',201,'developed',mode,'',False,'physical','none')
            a,_=run(args+(0,'balanced',14,False));b,_=run(args+(1,'balanced',14,False))
            self.assertEqual([r['score'] for r in a],[r['score'] for r in b])
        args=('test',201,'developed','open','',False,'recipes','none')
        a,_=run(args+(0,'balanced',14,False))
        self.assertTrue(all(not r['installs'] for r in a))
    def test_geology_conservation_concentration(self):
        n,w,t,d=SCENARIOS['corridor'];c=minimal_config(201,n,w,t,d,tuple(ROLES[:n]),fixed=True)
        world=make_hex_world(c);tot={p:sum(x.geology[p] for x in world.sites) for p in GOODS}
        opening(c,world,'corridor')
        for p in GOODS:self.assertAlmostEqual(sum(x.geology[p] for x in world.sites),tot[p])
if __name__=='__main__':unittest.main()

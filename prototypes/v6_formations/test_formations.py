import unittest,random
from formation import *
from integrated_formations import FormationConfig,FormationSystems,make_hex_world,run_formations,E
class TestFormation(unittest.TestCase):
    def test_paid_compositions(self):
        for recipe in RECIPES.values():self.assertAlmostEqual(profile(normalize(recipe,3))['cost'],3)
    def test_width_connected(self):
        cells={(x,y) for x in range(3) for y in range(3)}
        for p,n in WIDTH.items():
            f=footprint(cells,(1,1),p,(3,1))
            self.assertEqual(len(f),n);self.assertTrue(connected(f));self.assertTrue(f<=cells)
    def test_disjoint_rejected(self):
        with self.assertRaises(ValueError):Army({'rifle':1},{(0,0),(3,0)})
    def test_no_teleport(self):
        a=Army({'rifle':1},{(0,0)})
        self.assertFalse(a.redeploy({(3,0)},{(0,0),(1,0),(2,0),(3,0)},1))
        self.assertTrue(a.redeploy({(1,0)},{(0,0),(1,0)},1))
        self.assertGreater(a.fatigue,0)
    def test_no_remote_power(self):
        a=Army({'rifle':1},{(0,0)})
        self.assertEqual(a.power((4,0),True),0)
        self.assertEqual(a.power((1,0),False),0)
    def test_local_density(self):
        a=Army({'rifle':3},{(0,0)});b=Army({'rifle':3},{(0,0),(1,0),(2,0)})
        self.assertGreater(a.power((0,0),False),b.power((0,0),False))
    def test_entrench(self):
        a=Army({'rifle':1},{(0,0)});b=Army({'rifle':1},{(0,0)},entrenched=True)
        self.assertGreater(b.power((0,0),False),a.power((0,0),False))
    def test_artillery_cannot_hold(self):
        a=Army({'artillery':10},{(0,0)})
        x=engage([a],[],(1,0),random.Random(1),noise=False)
        self.assertTrue(x['win']);self.assertFalse(x['advance'])
    def test_supply_matters(self):
        a=Army({'rifle':2},{(0,0)},ready=.2);b=Army({'rifle':2},{(0,0)})
        self.assertLess(a.power((1,0),True),b.power((1,0),True))
    def test_adapter_runs(self):
        for mode in ('legacy','modular','footprint'):
            c=FormationConfig(actors=3,width=3,rounds=12,seed=11,geography='hex',frontier=True,combat=mode,activation='each')
            x=run_formations(c);self.assertGreaterEqual(x['score'],0)
            if mode!='legacy':self.assertGreaterEqual(x['hex_advances'],x['captures'])
    def test_selection_budget(self):
        c=FormationConfig(actors=3,width=3,rounds=10,seed=2,geography='hex',frontier=True,combat='footprint',activation='each')
        w=make_hex_world(c);s=FormationSystems(c,w);s.tick(1);e=E.economic(w,1,False,s)
        for i in range(c.actors):
            actions,idle,cash,procure=s.choose(i,e,1)
            self.assertGreaterEqual(cash,0);self.assertGreaterEqual(idle,0)
            self.assertLessEqual(procure,1.5+1e-7)
            ids=[a.unit for a in actions if a.unit>=0];self.assertEqual(len(ids),len(set(ids)))
            self.assertAlmostEqual(sum(a.cost for a in actions)+idle,e['by'][i]['capacity']+procure)
if __name__=='__main__':unittest.main()

import unittest
from fixtures import *
class TestStatecraft(unittest.TestCase):
    def setUp(self):
        c=StateConfig(actors=3,width=3,frontier=True,commerce='regional',expertise='aligned')
        self.s=Statecraft(c,E.make_world(erules(c)))
        self.s.transit[0,1]=10;self.s.transit[1,2]=10
    def test_competing_paths(self):
        rt=Network([(0,2,.25),(0,1,4),(1,2,4)])
        path,cost,mid=self.s.route_quotes(rt,(2,0),(0,0),1)
        self.assertEqual(mid,(1,))
        self.assertEqual(rt.move(path,4),4)
        self.assertEqual(self.s.route_quotes(rt,(2,0),(0,0),1)[2],())
    def test_transit_consent(self):
        rt=Network([(0,1,3),(1,2,3)])
        self.s.transit.clear()
        self.assertIsNone(self.s.route_quotes(rt,(2,0),(0,0),1))
    def test_embargo(self):
        self.s.w.embargo.add((0,2))
        self.assertIsNone(self.s.route_quotes(Network([(0,2,3)]),(2,0),(0,0),1))
    def test_shared_capacity_and_no_wash_trade(self):
        c=self.s.c
        gs={(i,0):E.Group((i,0),[]) for i in range(3)}
        g=gs[2,0];g.supply['oil']=4
        for i in (0,1):gs[i,0].demand['oil']=2
        rt=Network([(0,1,2),(1,2,2)])
        gold=[10.,10.,10.]
        self.s.market(self.s.w,1,gs,rt,list(gs),gold,True)
        self.assertAlmostEqual(gs[0,0].got['oil']+gs[1,0].got['oil'],2)
        self.assertAlmostEqual(sum(gold),30)
        self.assertAlmostEqual(gs[2,0].supply['oil'],2)
    def test_foreign_rights(self):
        a=rights(1,'offtake',True,False,1.,.75)
        b=rights(1,'offtake',True,True,1.,.75)
        self.assertGreater(a['rights_delivered'],b['rights_delivered'])
        self.assertGreater(b['unmet'],a['unmet'])
    def test_persistent_will(self):
        a=will_fixture(1,'contextual','attrition',1.)
        b=will_fixture(1,'contextual','shock',1.)
        self.assertLess(a['min_will'],b['min_will'])
        self.assertGreater(a['final'],a['min_will'])
    def test_shortage_and_progress(self):
        a=will_fixture(1,'contextual','shortage',1.)
        b=will_fixture(1,'contextual','winning',1.)
        self.assertLess(a['min_will'],b['min_will'])
    def test_expertise_requires_active_institution(self):
        s=self.s;e=E.economic(s.w,1,False,s);cap=s.w.nations[0].capital
        self.assertEqual(s.efficiency(0,'civil',e,1),0)
        s.institutions[0,'civil']=(cap,3)
        self.assertEqual(s.efficiency(0,'civil',e,2),0)
        self.assertGreater(s.efficiency(0,'civil',e,3),0)
    def test_will_does_not_gate_orders(self):
        c=StateConfig(actors=2,width=3,frontier=True,will_model='contextual')
        s=Statecraft(c,E.make_world(erules(c)));r=4;e=E.economic(s.w,r,False,s)
        s.will[0]=.95;a=s.options(0,e,r)
        s.will[0]=.1;b=s.options(0,e,r)
        self.assertEqual([(x.kind,x.target,x.unit,x.cost) for x in a],[(x.kind,x.target,x.unit,x.cost) for x in b])
    def test_reproducible(self):
        args=('regional','specialized','contextual',2,True,8100,1.,('aggressive','defender'))
        self.assertEqual(campaign(args),campaign(args))
if __name__=='__main__':unittest.main()

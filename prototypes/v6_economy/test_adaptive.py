import unittest
from adaptive import *

class TestAdaptive(unittest.TestCase):
    def test_map_scopes(self):
        for p in (3,4,6,8,12):
            for t in (2*p,3*p,5*p,8*p):
                for seed in range(4):
                    land,ns=generate(Config(p,t,seed=seed))
                    self.assertEqual(len(land),t)
                    self.assertEqual(len(ns),p)
                    self.assertEqual(sum(x.owner<0 for x in land),t-2*p)
                    for i in range(p):
                        ls=own(land,i)
                        self.assertEqual(len(ls),2)
                        self.assertIn(ls[0].id,ls[1].neighbors)
                        self.assertEqual(len(connected(ls,i)),2)
                        self.assertEqual(sum(x.capital==i for x in ls),1)
                    for l in land:
                        for j in l.neighbors:self.assertIn(l.id,land[j].neighbors)
    def test_connectivity(self):
        ls=[Land(0,owner=0,capital=0,neighbors=[1]),Land(1,owner=0,neighbors=[0,2],integration=1),Land(2,owner=0,neighbors=[1])]
        self.assertEqual([x.id for x in connected(ls,0)],[0])
        ls[1].integration=0
        self.assertEqual(len(connected(ls,0)),3)
    def test_trade_conservation_and_hostility(self):
        lands=[Land(0,owner=0,neighbors=[1]),Land(1,owner=1,neighbors=[0])]
        nations=[Nation(0,"industrial"),Nation(1,"maritime")]
        raw=[dict(oil=4,ore=0,food=2),dict(oil=0,ore=4,food=2)]
        demand=[dict(oil=1,ore=2,food=2),dict(oil=2,ore=1,food=2)]
        initial_gold=sum(x.gold for x in nations)
        res,deals=trade_round(lands,nations,raw,demand,set(),True,random.Random(0))
        self.assertTrue(deals)
        for g in GOODS:self.assertAlmostEqual(sum(x[g] for x in raw),sum(x[g] for x in res))
        self.assertAlmostEqual(sum(x.gold for x in nations),initial_gold)
        self.assertGreater(res[0]["ore"],raw[0]["ore"])
        self.assertGreater(res[1]["oil"],raw[1]["oil"])
        self.assertFalse(trade_round(lands,nations,raw,demand,{(0,1)},True,random.Random(0))[1])
    def test_maturation_and_damage(self):
        l=Land(0,owner=0,pop=3,projects=[("factory",2)])
        goods=[dict(oil=0,ore=0,food=3)]
        needs=[dict(oil=0,ore=0,food=2)]
        finish_projects([l],needs,goods,random.Random(0));self.assertEqual(l.factories,0)
        l.damage=1
        finish_projects([l],needs,goods,random.Random(0));self.assertEqual(l.factories,0)
        l.damage=0
        finish_projects([l],needs,goods,random.Random(0));self.assertEqual(l.factories,1)
    def test_models_and_reserve(self):
        ls=[Land(0,owner=0,pop=2,factories=3,infra=1)]
        n=Nation(0,"industrial",army=3,reserve=2)
        a,b,c=[labor_capacity(ls,n,k) for k in MODELS]
        self.assertGreater(a,b);self.assertGreater(b,c)
        operating(ls,n,"B",dict(oil=0,ore=3,food=2))
        self.assertGreaterEqual(n.reserve,0);self.assertLess(n.reserve,2)
    def test_standing_milestone_persists(self):
        ls=[Land(0,owner=0,pop=12,infra=2)]
        n=Nation(0,"industrial")
        score(ls,n,3,dict(oil=3,ore=3,food=8));before=n.milestones.copy();vp=n.vp
        score(ls,n,0,dict(oil=0,ore=0,food=0))
        self.assertEqual(n.milestones,before);self.assertLess(n.vp,vp)
    def test_run_invariants(self):
        for m in MODELS:
            c=Config(4,20,12,m,seed=3)
            a=run(c);self.assertEqual(a,run(c))
            self.assertLessEqual(a["conquers"],a["battles"])
            self.assertEqual(sum(a["nation_land"])+a["unclaimed"],c.territories)
            self.assertEqual(sum(a["nation_attacks"]),a["battles"])
            self.assertTrue(0<=a["unused"]<=1)
            self.assertEqual(sum(a[k] for k in ("grow","defend","attack","settle")),c.actors*c.rounds)
    def test_no_war_reference(self):
        a=run(Config(4,12,12,war=False,trade=False,seed=2))
        self.assertEqual(a["battles"],0);self.assertEqual(a["trade_deals"],0)
        self.assertEqual(a["conquers"],0)
        self.assertGreater(a["settlements"],0)

if __name__=="__main__": unittest.main()

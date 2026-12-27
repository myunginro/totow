import unittest
from sim import *

class TestEconomy(unittest.TestCase):
    def test_supply_condition(self):
        land=world()
        self.assertEqual(supplies(land,1)[0],5)
        land[2].damage=1
        self.assertEqual(supplies(land,1)[0],2.5)
        land[2].integration=1
        self.assertEqual(supplies(land,1)[0],0)

    def test_workforce_variants(self):
        land=world("labor")
        a=capacity(land,0,"A",4,8,8)[0]
        b=capacity(land,0,"B",4,8,8)[0]
        c=capacity(land,0,"C",4,8,8)[0]
        self.assertGreater(a,b)
        self.assertGreater(b,c)

    def test_fuel_ceiling(self):
        land=world()
        base=sum(t.base for t in land if t.owner==0)
        self.assertEqual(capacity(land,0,"A",1,0,10)[0],base)
        self.assertLessEqual(capacity(land,0,"A",1,.5,10)[3],1)

    def test_capture_and_neutral_counterfactual(self):
        p,_,_,_=simulate("B","peace",7)
        q,_,land,_=simulate("B","quick_war",7)
        self.assertEqual(land[2].owner,0)
        self.assertEqual(q[-1]["2_vp"],p[-1]["2_vp"])
        self.assertEqual(q[-1]["3_vp"],p[-1]["3_vp"])
        self.assertLess(q[2]["0_capacity"],q[-1]["0_capacity"])

    def test_attrition_cost(self):
        _,quick,_,_=simulate("B","quick_war",7)
        _,slow,_,_=simulate("B","attrition",7)
        self.assertGreater(slow[0].repairs,quick[0].repairs)
        self.assertGreater(slow[0].military,quick[0].military)
        self.assertLess(slow[0].capacity,quick[0].capacity)

    def test_trade_mutual_production_gain(self):
        _,peace,_,_=simulate("A","peace",7)
        _,trade,_,_=simulate("A","trade",7)
        self.assertGreater(trade[0].capacity,peace[0].capacity)
        self.assertGreater(trade[1].capacity,peace[1].capacity)

    def test_determinism_and_budgets(self):
        for m in MODELS:
            for scenario in SCENARIOS:
                h,s,land,n=simulate(m,scenario,3,map_type="labor")
                self.assertEqual(h,simulate(m,scenario,3,map_type="labor")[0])
                for x in s:
                    self.assertAlmostEqual(x.capacity,x.invest+x.military+x.repairs+x.unused)
                self.assertTrue(all(0<=x.reserve<=6 for x in n))
                self.assertTrue(all(0<=t.damage<=2 and t.factories<=t.slots for t in land))
                self.assertTrue(all(h[j][f"{i}_milestone"]<=h[j+1][f"{i}_milestone"] for i in range(4) for j in range(len(h)-1)))

if __name__=="__main__": unittest.main()

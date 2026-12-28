import unittest
from reference import *
class ReferenceTests(unittest.TestCase):
    def model(self,**mods):
        c=config(2,3,3,'continental',True,('industrial','fortress','maneuver'),**mods)
        w=make_hex_world(c);s=Reference(c,w)
        e=E.economic(w,1,True,s);s.opening_power=[d['power'] for d in e['by']]
        return c,w,s,e
    def test_opening_peace(self):
        c,w,s,e=self.model()
        for i in range(c.actors):self.assertFalse(any(a.kind in WAR for a in s.options(i,e,1)))
    def test_planner_budget_and_no_conflicts(self):
        c,w,s,e=self.model()
        for i in range(c.actors):
            acts,remaining,cash,procure=s.choose(i,e,1)
            self.assertGreaterEqual(cash,-EPS);self.assertLessEqual(procure,1.5+EPS)
            self.assertEqual(len({a.unit for a in acts if a.unit>=0}),sum(a.unit>=0 for a in acts))
            projects=[(a.kind,a.target) for a in acts if a.kind in ('industry','extract','link','warehouse','repair','office','administer','fort')]
            self.assertEqual(len(set(projects)),len(projects))
            self.assertLessEqual(sum(a.kind not in OPERATIONS for a in acts),c.slots)
            self.assertAlmostEqual(sum(a.cash+a.bid for a in acts)+2*procure,w.nations[i].gold-cash)
            self.assertAlmostEqual(sum(a.cost for a in acts),e['by'][i]['capacity']-remaining+procure)
    def test_cash_stock_not_direct_standing(self):
        c,w,s,e=self.model()
        s.evaluate_standing(e,1);before=e['by'][0]['score']
        # Reset checkpoint maturity to compare exact same state, not elapsed time.
        s.cap_streak.clear();s.milestones.clear();w.nations[0].gold+=100
        s.evaluate_standing(e,1);self.assertAlmostEqual(before,e['by'][0]['score'])
    def test_maturity_lost_durable_persists(self):
        c,w,s,e=self.model()
        e['by'][0]['power']=4.;e['by'][0]['installed']=4.
        for r in range(1,4):s.evaluate_standing(e,r)
        self.assertEqual(s.cap_streak[0,'industry'],3);self.assertIn('industry',s.milestones[0])
        e['by'][0]['power']=0;s.evaluate_standing(e,4)
        self.assertEqual(s.cap_streak[0,'industry'],0);self.assertIn('industry',s.milestones[0])
    def test_crisis_sustained_and_no_early_declaration(self):
        c,w,s,e=self.model(earliest_crisis=4)
        cr=FinalCrisis(c)
        s.qualification={i:{k:k=='industrial' and i==0 for k in ROUTES} for i in range(c.actors)}
        for r in range(1,4):cr.checkpoint(s,e,r,lambda i,k:True)
        self.assertEqual(cr.start,0)
        cr.checkpoint(s,e,4,lambda i,k:True)
        self.assertEqual(cr.start,4);self.assertEqual(cr.end,10)
        s.qualification[0]['industrial']=False
        cr.checkpoint(s,e,5,lambda i,k:True);self.assertEqual(cr.end,10)
    def test_crisis_wait_fallback(self):
        c,w,s,e=self.model()
        cr=FinalCrisis(c);s.qualification={i:{k:True for k in ROUTES} for i in range(c.actors)}
        for r in range(1,c.rounds-c.crisis_window+1):cr.checkpoint(s,e,r,lambda i,k:False)
        self.assertEqual(cr.end,c.rounds);self.assertEqual(cr.declarations,[])
    def test_crisis_declaration_no_points_or_treaty_change(self):
        c,w,s,e=self.model(earliest_crisis=1,crisis_checks=1)
        cr=FinalCrisis(c);s.qualification={i:{k:k=='military' and i==0 for k in ROUTES} for i in range(c.actors)}
        gold=[n.gold for n in w.nations];score=[d['score'] for d in e['by']];pacts=s.pacts.copy()
        cr.checkpoint(s,e,1,lambda i,k:True)
        self.assertEqual(gold,[n.gold for n in w.nations]);self.assertEqual(score,[d['score'] for d in e['by']]);self.assertEqual(pacts,s.pacts)
    def test_fixed_never_early(self):
        c,w,s,e=self.model(end_mode='fixed',earliest_crisis=1,crisis_checks=1)
        cr=FinalCrisis(c);s.qualification={i:{k:True for k in ROUTES} for i in range(c.actors)}
        cr.checkpoint(s,e,2,lambda i,k:True)
        self.assertEqual(cr.start,0);self.assertEqual(cr.end,c.rounds)
    def test_opening_territory_does_not_qualify(self):
        c,w,s,e=self.model()
        s.evaluate_standing(e,1)
        self.assertTrue(all(not q['territorial'] for q in s.qualification.values()))
    def test_no_estate_currency_or_science_points(self):
        c,w,s,e=self.model();s.observe(e,1)
        self.assertEqual(c.estates,'none');self.assertEqual(sum(s.funds.values()),0)
        self.assertFalse(s.offers)
    def test_end_to_end_conservation_and_deadline(self):
        c,w,s,e=self.model(rounds=14,earliest_crisis=6)
        h,s,cr=run_reference(c)
        self.assertEqual(h[-1]['round'],cr.end);self.assertTrue(all(n.gold>=-EPS for n in s.w.nations))
        self.assertTrue(all(not any(k in WAR for k,*_ in acts) for r,i,acts in s.turn_plans if r<=c.opening_grace))
    def test_minimal_preset(self):
        c=minimal_config(2,3,3,'continental',False)
        self.assertEqual(c.knowledge,'basic');self.assertEqual(c.estates,'none')
        self.assertEqual(c.expertise,'none');self.assertEqual(c.foreign,'none')
        self.assertEqual(c.expansion_cost,1.30);self.assertTrue(c.developed_trigger)
        self.assertEqual(c.crisis_window,7)
    def test_closed_has_no_real_shipments(self):
        c,w,s,e=self.model(diplomacy='closed',foreign='none',rounds=12,end_mode='fixed')
        h,s,cr=run_reference(c)
        self.assertTrue(all(z['trade']==0 for z in h))
if __name__=='__main__':unittest.main()

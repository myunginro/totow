import unittest
from development import *

class Tests(unittest.TestCase):
    def model(self,**kw):
        c=DevelopmentConfig(actors=2,width=3,rounds=16,geography='hex',frontier=True,assets='old',foreign='none',investment='none',**kw)
        w=make_hex_world(c);return c,w,Development(c,w)
    def test_default_solver_unchanged(self):
        self.assertNotIn('precision',E.recipes(E.Rules(recipe_mode='adaptive')))
        self.assertTrue(E.Rules().commerce_standing)
    def test_no_commerce_standing(self):
        c,w,s=self.model();self.assertFalse(w.rules.commerce_standing)
        self.assertIn('precision',E.recipes(w.rules))
    def test_practice_actual_output_only(self):
        c,w,s=self.model(knowledge='practice')
        g=E.Group((0,0),[]);g.recipes={'heavy':99};g.recipe_output={'heavy':0}
        e={'groups':{g.key:g}}
        s.observe(e,1);self.assertNotIn((0,'precision'),s.know)
        g.recipe_output['heavy']=c.learning;s.observe(e,2)
        self.assertIn((0,'precision'),s.know);self.assertNotIn((0,'modular'),s.know)
    def test_research_can_pivot_without_practice(self):
        c,w,s=self.model(knowledge='research')
        cap=w.nations[0].capital;s.research[0,'precision']=(cap,4,'research')
        s.tick(3);self.assertNotIn((0,'precision'),s.know)
        s.tick(4);self.assertIn((0,'precision'),s.know)
    def test_research_lost_when_site_captured(self):
        c,w,s=self.model(knowledge='research');cap=w.nations[0].capital
        s.research[0,'precision']=(cap,4,'research');w.sites[cap].owner=1
        s.tick(4);self.assertNotIn((0,'precision'),s.know);self.assertEqual(s.stats['research_lost'],1)
    def test_research_delayed_by_damage(self):
        c,w,s=self.model(knowledge='research');cap=w.nations[0].capital
        s.research[0,'precision']=(cap,4,'research');w.sites[cap].damage=.9
        s.tick(4);self.assertNotIn((0,'precision'),s.know)
        w.sites[cap].damage=0;s.tick(5);self.assertIn((0,'precision'),s.know)
    def test_advanced_opportunity_not_basics_locked(self):
        c,w,s=self.model(knowledge='basic');e=E.economic(w,1,False,s)
        out=s.options(0,e,1)
        self.assertTrue(any(a.kind=='industry' for a in out))
        self.assertFalse(any(a.kind=='industry' and a.item in FAMILIES for a in out))
    def test_earmarks_conserved(self):
        c,w,s=self.model(estates='conditional');e=E.economic(w,1,True,s)
        before=sum(n.gold for n in w.nations);s.observe(e,1)
        self.assertAlmostEqual(before,sum(n.gold for n in w.nations)+sum(s.funds.values()))
        s.resolve_orders(e,1)
        self.assertAlmostEqual(s.estate_in,s.estate_out+sum(s.funds.values()))
    def test_license_paid(self):
        from experiments import pivot
        a=pivot((0,'license',True,False,10,'standard'))
        b=pivot((0,'research',True,False,10,'standard'))
        self.assertEqual(a['fee'],1.25);self.assertGreater(a['seller_cash'],b['seller_cash'])
        self.assertLess(a['first'],b['first'])
    def test_service_accelerates_paid_factory(self):
        c,w,s=self.model(estates='service')
        cap=w.nations[0].capital;e=E.economic(w,1,True,s)
        a=Action(99,1.,.9,'industry',cap,'standard')
        s.offers[0]={s.key_action(a):('industrial',0.)}
        s.choose=lambda i,e,r: ([a] if i==0 else [],e['by'][i]['capacity']-(1 if i==0 else 0),w.nations[i].gold-(.9 if i==0 else 0),0.)
        cash=w.nations[0].gold;old=w.sites[cap].factories
        s.resolve_orders(e,1)
        self.assertEqual(w.sites[cap].factories,old+1)
        self.assertEqual(w.sites[cap].timer,1)
        self.assertAlmostEqual(w.nations[0].gold,cash-.9)
        self.assertEqual(s.estate_used['industrial','industry'],1)
        self.assertEqual(s.estate_out,0.)
    def test_all_modes(self):
        for k in ('basic','free','practice','research','hybrid','diffusion'):
            c,w,s=self.model(knowledge=k,estates='conditional')
            h,s=run(c,w,s);self.assertEqual(len(h),c.rounds)
            self.assertAlmostEqual(s.estate_in,s.estate_out+sum(s.funds.values()))

if __name__=='__main__':unittest.main()

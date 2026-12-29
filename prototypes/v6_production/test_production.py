import unittest
from production import *
class Tests(unittest.TestCase):
    def model(self,ru=ProductionRules('G','elastic',output='stock',major_only=True,implicit_retrofit=True)):
        c=minimal_config(3,3,4,'continental',True,fixed=True);w=make_hex_world(c);s=ProductionGame(c,w,ru);e=E.economic(w,1,True,s);s.production_limit.update(s.limit_sites(0,e));return c,w,s,e
    def test_nonfree_cost(self):
        with self.assertRaises(AssertionError):ProductionRules(procurement_cost=.5)
    def test_credit_bounds_and_reservation(self):
        c,w,s,e=self.model();t=w.sites[w.nations[0].capital];s.bins[t.id]['works']=3.
        a=Action(3.,2.,1.,'industry',t.id,'standard');r=Counter()
        q,used=s.local_credit(0,a,e,r);self.assertAlmostEqual(q,.8)
        r.update({(t.id,'works'):2.7});q,used=s.local_credit(0,a,e,r);self.assertAlmostEqual(q,.3)
        self.assertEqual(s.bins[t.id]['works'],3.)
    def test_no_wrong_region_credit(self):
        c,w,s,e=self.model();t=w.sites[w.nations[0].capital]
        others=[q for q in E.owner_sites(w,0) if e['keys'][q.id]!=e['keys'][t.id]]
        if not others:self.skipTest('fixture lacks distinct regions')
        s.bins[others[0].id]['works']=2.
        a=Action(3,2,1,'industry',t.id,'standard');self.assertEqual(s.local_credit(0,a,e,Counter())[0],0.)
    def test_no_wrong_product_credit(self):
        c,w,s,e=self.model(ProductionRules('G','elastic',output='split'));t=w.sites[w.nations[0].capital];s.bins[t.id]['arms']=2.
        a=Action(3,2,1,'industry',t.id,'standard');self.assertEqual(s.local_credit(0,a,e,Counter())[0],0.)
    def test_no_free_credit_from_unproduced_orders(self):
        c,w,s,e=self.model();t=w.sites[w.nations[0].capital]
        wallet=Wallet({'flex':10.});orders=[];m=s.plan_manufacturing(0,e,1,wallet,10.,Counter(),orders)
        self.assertGreaterEqual(m,0.)
        self.assertEqual(sum(s.bins[t.id].values()),0.)
        a=Action(3,2,1,'industry',t.id,'standard');self.assertEqual(s.local_credit(0,a,e,Counter())[0],0.)
    def test_stock_paid_at_least_credit(self):
        c,w,s,e=self.model();wallet=Wallet({'flex':20.});orders=[];m=s.plan_manufacturing(0,e,1,wallet,20.,Counter(),orders)
        self.assertGreaterEqual(m+EPS,sum(q for _,_,q,_ in orders))
        self.assertAlmostEqual(m,20.-sum(wallet.left.values()))
    def test_inventory_bounded_and_zero_output(self):
        c,w,s,e=self.model();wallet=Wallet({'flex':20.});s.production_limit={};orders=[]
        self.assertEqual(s.plan_manufacturing(0,e,1,wallet,20.,Counter(),orders),0.)
    def test_naval_requires_coastal_connected_site(self):
        c,w,s,e=self.model(ProductionRules('G','elastic',output='split'))
        for t in E.owner_sites(w,0):
            if not t.coast or not t.link:self.assertFalse(s.site_allowed(0,t,'naval',e))
    def test_stock_destroyed_and_capture_conserved(self):
        c,w,s,e=self.model();j=w.nations[0].capital;s.bins[j]['works']=2.;s.manufactured['works']=2.;w.sites[j].owner=1
        s.tick(2);s.ledger();self.assertLess(s.bins[j]['works'],2.)
        self.assertGreater(s.discarded['works'],0.)
    def test_actual_route_required(self):
        c,w,s,e=self.model();t=w.sites[w.nations[0].capital];others=[q for q in E.owner_sites(w,0) if e['keys'][q.id]!=e['keys'][t.id]]
        if not others:self.skipTest('fixture lacks distinct regions')
        s.bins[others[0].id]['works']=2.;s.manufactured['works']=2.
        for k in e['edge_limit']:e['edge_used'][k]=e['edge_limit'][k]
        self.assertEqual(s.draw_supply(0,'works',t.id,1.,e,1),0.)
        s.ledger()
    def test_routed_project_goods_conserve_and_use_freight(self):
        c,w,s,e=self.model(ProductionRules('G','elastic',output='stock',route_projects=True))
        own=E.owner_sites(w,0);route=s.route(e)
        pair=next(((a,b) for a in own for b in own if e['keys'][a.id]!=e['keys'][b.id] and route.path(e['keys'][a.id],e['keys'][b.id]) is not None),None)
        self.assertIsNotNone(pair)
        a,b=pair;b.warehouse=max(1,b.warehouse)
        s.bins[a.id]['works']=2.;s.manufactured['works']=2.
        s.next_need[0,b.id]['works']=.8
        before=sum(e['edge_used'].values());s.route_project_stocks(e,1)
        self.assertGreater(s.bins[b.id]['works'],0.);self.assertGreater(sum(e['edge_used'].values()),before)
        self.assertEqual(s.consumed['works'],0.);s.ledger()
    def test_foundational_work_can_recover_weak_opening(self):
        for foundation in (False,True):
            c=minimal_config(2,3,3,'continental',False,fixed=True,rounds=14);w=make_hex_world(c)
            for t in E.owner_sites(w,0):t.factories=0;t.recipes={}
            s=ProductionGame(c,w,ProductionRules('A2','hard',output='stock',foundation=foundation,major_only=True));h,s,_=run_reference(c,w,s);s.ledger()
            self.assertTrue(all(x['paid']+x['direct']<=x['gross']+x['procure']+1e-6 for x in s.audit))
    def test_adaptive_hand_one_for_one(self):
        c,w,s,e=self.model(ProductionRules('A2','elastic',output='stock',hand_fix='adapt',major_only=True))
        for i in range(c.actors):s.known[i].update(range(len(CAT)))
        raw=s.raw(0,e,1);s._plan(0,e,1,raw)
        self.assertEqual(len(s.hands[0]),3)
        self.assertEqual(len(set(s.hands[0]+s.draw[0]+s.discard[0])),len(s.known[0]))
    def test_paid_maintenance_and_campaign(self):
        for mode in ('none','flow','stock','dual','split'):
            c=minimal_config(6,3,3,'continental',False,fixed=True,rounds=15);w=make_hex_world(c);s=ProductionGame(c,w,ProductionRules('A2','elastic',output=mode,hand_fix='adapt',major_only=True))
            h,s,cr=run_reference(c,w,s);s.ledger()
            self.assertTrue(all(x['paid']+x['direct']<=x['gross']+x['procure']+1e-6 for x in s.audit))
            self.assertTrue(all(x['national']<=c.slots for x in s.audit))
            self.assertTrue(all(spent<=rebate+EPS and got<=need+EPS for _,_,need,got,rebate,spent in s.maintenance_rows))
    def test_no_card_legacy_same_campaign(self):
        c=minimal_config(1,3,3,'continental',False,fixed=True,rounds=14);w=make_hex_world(c);a=ProductionGame(c,w,ProductionRules('G','elastic',output='none',major_only=True,implicit_retrofit=True))
        h,a,_=run_reference(c,w,a)
        w2=make_hex_world(c);b=CapabilityGame(c,w2,Rules('G','elastic',major_only=True,implicit_retrofit=True));h2,b,_=run_reference(c,w2,b)
        self.assertEqual([x['scores'] for x in h],[x['scores'] for x in h2])
if __name__=='__main__':unittest.main()

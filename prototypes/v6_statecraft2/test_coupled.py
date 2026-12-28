import unittest
from fixtures import *
from choices import institute_case
class TestCoupled(unittest.TestCase):
    def setUp(self):
        c=CoupledConfig(actors=3,width=3,frontier=True,seed=881,geography='hex')
        self.w=make_hex_world(c);self.s=Coupled(c,self.w)
    def test_freight_payment(self):
        s=self.s;rt=Network([(0,1,3),(1,2,3)])
        s.transit.update({(0,1):10,(1,2):10})
        gs={(i,0):E.Group((i,0),[]) for i in range(3)}
        gs[0,0].demand['oil']=2;gs[2,0].supply['oil']=3
        gold=[10.,10.,10.];s.market(self.w,1,gs,rt,list(gs),gold,True)
        self.assertAlmostEqual(sum(gold),30.)
        self.assertAlmostEqual(gs[0,0].got['oil'],2.)
        self.assertGreater(gold[1],10.)
        self.assertAlmostEqual(s.carrier_by[1],2.)
        self.assertAlmostEqual(rt.res[E.pair((0,0),(1,0))],1.)
    def test_preview_has_no_royalty_or_right_record(self):
        s=self.s;t=self.w.sites[self.w.nations[1].capital]
        t.geology['oil']=8;t.extraction['oil']=1
        s.licenses=[Right(0,1,t.id,'oil',1,1,5,built=True)]
        E.economic(self.w,1,False,s)
        self.assertEqual(s.licenses[0].delivered,0)
        self.assertEqual(s.stats['right_entitled'],0)
    def test_no_offtake_takes_domestic_demand(self):
        s=self.s;t=self.w.sites[self.w.nations[1].capital]
        s.licenses=[Right(0,1,t.id,'oil',2,1,5,built=True)]
        gs={(i,0):E.Group((i,0),[]) for i in range(3)}
        gs[1,0].sites=[t];gs[1,0].got['oil']=2;gs[1,0].demand['oil']=2
        gs[0,0].demand['oil']=2;gold=[10.,10.,10.]
        s.market(self.w,1,gs,Network([(0,1,3)]),list(gs),gold,True)
        self.assertEqual(gs[0,0].got['oil'],0);self.assertEqual(gs[1,0].got['oil'],2)
    def test_rights_suspend_under_war(self):
        s=self.s;t=self.w.sites[self.w.nations[1].capital];s.licenses=[Right(0,1,t.id,'oil',1,1,5,built=True)]
        self.w.hostile[0,1]=1
        gs={(i,0):E.Group((i,0),[]) for i in range(3)};gs[1,0].sites=[t];gs[1,0].supply['oil']=3;gs[0,0].demand['oil']=2
        s.market(self.w,1,gs,Network([(0,1,3)]),list(gs),[10.,10.,10.],True)
        self.assertEqual(s.stats['right_delivered'],0);self.assertEqual(s.stats['right_entitled'],1)
    def test_asset_specific_and_restore(self):
        r=asset_case((9100,'oil','continental','cells'))
        self.assertAlmostEqual(r['oil_lost'],3.);self.assertAlmostEqual(r['food_lost'],0.);self.assertEqual(r['owner'],1)
    def test_port_loss_only_on_maritime_edge(self):
        a=asset_case((9100,'port','continental','cells'));b=asset_case((9100,'port','island','cells'))
        self.assertAlmostEqual(a['capacity_lost'],0.);self.assertGreater(b['capacity_lost'],0.)
    def test_consent_and_real_delivery(self):
        a=terms_case((9500,'access',.5,.75,True,'terms'))
        b=terms_case((9500,'access',.5,.75,False,'terms'))
        self.assertEqual(a['accept'],1);self.assertGreater(a['delivered'],0);self.assertEqual(b['accept'],0)
    def test_no_forced_peace(self):
        r=terms_case((9500,'territory',.75,.75,True,'terms'));self.assertEqual(r['accept'],0)
    def test_defense_goal_without_conquest(self):
        s=self.s;site=self.w.nations[0].capital;g=Goal(0,1,site,'defense',1)
        self.assertEqual(s.goal_progress(g),1)
        s.footholds[1,site]={s.asset_cells[site]['oil']}
        self.assertLess(s.goal_progress(g),1)
    def test_access_not_paper(self):
        s=self.s;site=self.w.nations[1].capital;g=Goal(0,1,site,'access',1)
        s.licenses=[Right(0,1,site,'oil',1,1,5,built=True)]
        self.assertEqual(s.goal_progress(g),0)
        g.delivered=2;self.assertEqual(s.goal_progress(g),1)
    def test_low_will_no_order_gate(self):
        s=self.s;e=E.economic(self.w,4,False,s)
        s.will[0]=.9;a=s.options(0,e,4)
        s.will[0]=.2;b=s.options(0,e,4)
        self.assertEqual([(x.kind,x.target,x.unit) for x in a],[(x.kind,x.target,x.unit) for x in b])
        for x,y in zip(a,b):
            if x.kind not in ('mobilize','reinforce'):self.assertEqual(x.cash,y.cash)
    def test_institution_retains_ordinary_option(self):
        a=institute_case((9800,'factory',True,False));b=institute_case((9800,'academy',True,False))
        self.assertGreater(a['projects'],0);self.assertGreater(b['projects'],0)
        self.assertGreater(b['completion'],0)
    def test_targeting_stays_within_legal_candidates(self):
        s=self.s;s.c=replace(s.c,target_assets=True)
        site=self.w.nations[1].capital;loc=s.asset_cells[site]
        s.goals[0,1]=Goal(0,1,site,'access',1)
        candidates={loc['oil'],loc['industry']}
        self.assertEqual(s.select_attack_cell(0,site,candidates,loc['industry'],None,1),loc['oil'])
        self.assertEqual(s.select_attack_cell(0,site,{loc['industry']},loc['industry'],None,1),loc['industry'])
    def test_maritime_bypass(self):
        a=maritime_case((9900,False,'port-held','cells'));b=maritime_case((9900,True,'port-held','cells'))
        self.assertGreater(b['oil_import'],a['oil_import'])
    def test_quoted_freight_matches_payment(self):
        s=self.s;s.transit.update({(0,1):10,(1,2):10})
        net=Network([(0,1,3),(1,2,3)])
        path,cost,mids=s.route_quotes(net,(2,0),(0,0),1)
        self.assertAlmostEqual(cost,sum(s.freight(net,path,0,2,mids).values()))
    def test_reproducible(self):
        args=('coupled',2,3,True,'continental',9100)
        self.assertEqual(job_run(args),job_run(args))
if __name__=='__main__':unittest.main()

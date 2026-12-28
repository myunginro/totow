import unittest
from campaign_lab import *
from civil_lab import merchant_case,institution_case
from concessions import case as concession_case
from estate_choices import case as estate_case
class Validation(unittest.TestCase):
    def test_path_disconnect(self):
        c=LabConfig(actors=2,width=3,frontier=True,geography='hex',seed=3)
        w=make_hex_world(c);src=w.nations[0].capital
        adjacent=[a for a in w.adj[src] if w.sites[a].owner==0]
        self.assertTrue(adjacent);target=adjacent[0]
        self.assertTrue(owned_path(w,0,src,target))
        for a in w.adj[src]:w.cut.add(E.pair(src,a))
        self.assertEqual(owned_path(w,0,src,target),[])
    def test_queue_arrives_only_after_paid_order_delay(self):
        c=LabConfig(actors=2,width=3,frontier=True,geography='hex',seed=3,recruiting='regional')
        w=make_hex_world(c);s=CampaignLab(c,w);n=w.nations[0];loc=n.capital
        before=len(s.alive(0));s.deliveries.append(Delivery(0,'line',loc,loc,loc,-1,2))
        s.tick(1);self.assertEqual(len(s.alive(0)),before)
        s.tick(2);self.assertEqual(len(s.alive(0)),before+1)
    def test_queue_cut_delays(self):
        c=LabConfig(actors=2,width=3,frontier=True,geography='hex',seed=3,recruiting='regional')
        w=make_hex_world(c);s=CampaignLab(c,w);loc=w.nations[0].capital
        target=next(a for a in w.adj[loc] if w.sites[a].owner==0)
        for a in w.adj[loc]:w.cut.add(E.pair(loc,a))
        s.deliveries.append(Delivery(0,'line',loc,loc,target,-1,0));s.tick(1)
        self.assertEqual(len(s.deliveries),1);self.assertEqual(s.stats['queue_delayed'],1)
    def test_fallback_owned_neighbor(self):
        c=LabConfig(actors=2,width=3,frontier=True,geography='hex',seed=3,retreat=True)
        w=make_hex_world(c);s=CampaignLab(c,w);u=s.alive(0)[0];old=u.site
        if s.fallback(u,old,1):
            self.assertIn(u.site,w.adj[old]);self.assertEqual(w.sites[u.site].owner,0);self.assertEqual(u.ready_at,3)
    def test_fee_refusal(self):
        x=merchant_case(68000,'service',.65,1.5,False)
        self.assertEqual(x['service_volume'],0);self.assertEqual(x['fees'],0)
    def test_bypass(self):
        a=merchant_case(68000,'service',.35,1.5,False);b=merchant_case(68000,'service',.35,1.5,True)
        self.assertLess(b['service_volume'],a['service_volume'])
        self.assertGreater(b['delivery'],0)
    def test_institution_requires_consent(self):
        x=institution_case(69000,'shared','none',False);y=institution_case(69000,'shared','none',True)
        self.assertEqual(x['foreign'],0);self.assertGreater(y['foreign'],0)
    def test_no_free_estate_support(self):
        self.assertEqual(institution_case(69000,'industry','conditional',True)['endorsement'],0)
        self.assertEqual(institution_case(69000,'domestic','conditional',True)['endorsement'],1)
    def test_concession_consent_and_cancellation(self):
        a=concession_case(69500,'foreign',.6,False,False)
        b=concession_case(69500,'foreign',.6,False,True)
        c=concession_case(69500,'foreign',.85,False,False)
        self.assertGreater(a['royalty'],b['royalty']);self.assertFalse(c['accepted']);self.assertEqual(c['royalty'],0)
    def test_estate_supported_only_on_matching_asset(self):
        self.assertEqual(estate_case(69800,'estate',True,5.,5)['endorsement'],1)
        self.assertEqual(estate_case(69800,'oil',True,5.,5)['endorsement'],0)
    def test_counter_requires_prepared_reserve(self):
        c=LabConfig(actors=2,width=3,frontier=True,geography='hex',seed=3,reclaim=True)
        w=make_hex_world(c);s=CampaignLab(c,w);u=next((u for u in s.alive() if any(w.sites[j].owner not in (-1,u.owner) for j in w.adj[u.site])),None)
        self.assertIsNotNone(u);j=next(j for j in w.adj[u.site] if w.sites[j].owner not in (-1,u.owner))
        w.sites[j].integration=2;s.lost[u.owner,j]=3;s.readiness=lambda *a:1.
        s.tick(4);e=E.economic(w,4,False,s)
        self.assertFalse(any(a.item=='counter' for a in s.options(u.owner,e,4)))
        s.reserve_ready[u.id]=(3,9)
        self.assertTrue(any(a.item=='counter' and a.target==j for a in s.options(u.owner,e,4)))
if __name__=='__main__':unittest.main()

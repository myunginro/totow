import unittest
from agendas import *

class Tests(unittest.TestCase):
    def model(self,**kw):
        c=AgendaConfig(actors=2,width=3,rounds=18,geography='hex',frontier=True,contested_map=False,
            assets='old',expertise='none',investment='none',foreign='none',knowledge='basic',activation='each',
            recruiting='regional',will_model='contextual',**kw)
        w=make_hex_world(c);s=Agendas(c,w)
        e=E.economic(w,1,True,s)
        return c,w,s,e
    def test_result_not_order_spam(self):
        c,w,s,e=self.model()
        a=Agenda(0,'industrial','output',-1,1.5,1,7,agreed=True);s.active_agendas[0,'industrial']=a
        e['by'][0]['power']=1.6;s.observe(e,2)
        self.assertNotIn((0,'industrial'),s.service_tokens)
        e['by'][0]['power']=1.4;s.observe(e,3)
        e['by'][0]['power']=1.6;s.observe(e,4)
        self.assertNotIn((0,'industrial'),s.service_tokens)
        s.observe(e,5);self.assertIn((0,'industrial'),s.service_tokens)
        self.assertEqual(s.agenda_stats['completed'],1)
    def test_trade_uses_real_delivery_not_deal(self):
        c,w,s,e=self.model();a=Agenda(0,'commercial','trade',1,.4,1,7)
        s.last_delivery.clear();s.rights.add((0,1));self.assertEqual(s.state(a,e),0.)
        s.last_delivery[1,0,'oil']=.3;self.assertAlmostEqual(s.state(a,e),.3)
        s.last_delivery[0,1,'food']=.2;self.assertAlmostEqual(s.state(a,e),.5)
    def test_territory_requires_integration(self):
        c,w,s,e=self.model();t=w.sites[w.nations[0].capital]
        a=Agenda(0,'land','region',t.region,1,1,7);before=s.state(a,e)
        t.integration=1;self.assertEqual(s.state(a,e),before-1)
    def test_claim_measures_actual_foothold(self):
        c,w,s,e=self.model();t=w.sites[w.nations[1].capital]
        a=Agenda(0,'land','claim',t.id,.4,1,7);self.assertEqual(s.state(a,e),0)
        cells=sorted(s.cells(t.id));s.footholds[0,t.id]=set(cells[:3])
        self.assertAlmostEqual(s.state(a,e),3/len(cells))
    def test_ignored_offer_no_breach(self):
        c,w,s,e=self.model();a=Agenda(0,'land','region',-999,5,1,3,agreed=False)
        s.active_agendas[0,'land']=a
        s.observe(e,3);self.assertEqual(s.agenda_stats['breached'],0);self.assertFalse(s.cooldown)
    def test_breach_revokes_unused_upfront_support(self):
        c,w,s,e=self.model(reward_timing='upfront');a=Agenda(0,'land','region',-999,5,1,3,agreed=True)
        s.active_agendas[0,'land']=a;s.service_tokens[0,'land']=4
        s.observe(e,3)
        self.assertNotIn((0,'land'),s.service_tokens)
        self.assertEqual(s.cooldown[0,'land'],3+c.breach_cooldown)
        self.assertEqual(s.agenda_stats['breached'],1)
    def test_one_voluntary_pledge(self):
        c,w,s,e=self.model(pledge_slots=1,reward_timing='upfront')
        s.observe(e,1)
        for i in range(c.actors):
            self.assertLessEqual(sum(k[0]==i for k in s.active_agendas),1)
            self.assertLessEqual(sum(k[0]==i for k in s.service_tokens),1)
    def test_opposed_interests_on_same_action(self):
        c,w,s,e=self.model();t=w.sites[w.nations[1].capital]
        land=Agenda(0,'land','region',t.region,1,1,7)
        commerce=Agenda(0,'commercial','trade',1,.4,1,7)
        x=Action(4.,2.,.5,'prepare',t.id)
        self.assertEqual(s.relevance(land,x,e),1.)
        self.assertEqual(s.relevance(commerce,x,e),-1.)
    def test_no_ordinary_order_removed(self):
        c,w,s,e=self.model();normal=Development.options(s,0,e,1)
        t=w.sites[w.nations[1].capital];s.active_agendas[0,'commercial']=Agenda(0,'commercial','trade',1,.5,1,7,agreed=True)
        new=s.options(0,e,1)
        self.assertEqual({s.key_action(x) for x in normal},{s.key_action(x) for x in new})
    def test_no_points_for_agreement(self):
        c,w,s,e=self.model(reward_timing='upfront')
        before=[n.scores[:] for n in w.nations]
        s.observe(e,1)
        self.assertEqual(before,[n.scores for n in w.nations])
    def test_hub_loss_prevents_service_not_order(self):
        c,w,s,e=self.model();cap=w.nations[0].capital
        x=Action(3.,2.6,.9,'industry',cap,'standard')
        s.service_tokens[0,'industrial']=5;self.assertEqual(s.service_for(0,x,1),'industrial')
        w.sites[cap].owner=1;self.assertIsNone(s.service_for(0,x,1))
    def test_coordination_one_offer_paid(self):
        c,w,s,e=self.model(reward_timing='upfront',service_model='coordination')
        s.service_tokens[0,'industrial']=5;s.service_tokens[0,'commercial']=5
        raw={s.key_action(x):x for x in Development.options(s,0,e,1)}
        out=s.options(0,e,1)
        discounts=[x for x in out if x.cost<raw[s.key_action(x)].cost-EPS]
        self.assertEqual(len(discounts),1)
        a=discounts[0];key,estate,saved=s.flex_offers[0]
        self.assertAlmostEqual(raw[key].cost-a.cost,saved)
        self.assertEqual(raw[key].cash,a.cash)
        self.assertEqual(raw[key].bid,a.bid)
        self.assertGreater(a.cost,0)
        self.assertEqual(s.key_action(a),key)
        s.choose=lambda i,e,r:([a] if i==0 else [],0.,w.nations[i].gold,0.)
        s.resolve_orders(e,1)
        self.assertEqual(s.agenda_stats['services'],1)
        self.assertNotIn((0,estate),s.service_tokens)
        self.assertEqual(len(s.service_tokens),1)
    def test_event_signature_does_not_repeat(self):
        c,w,s,e=self.model(review_mode='event')
        offered=s.propose(0,e,1);s.seen_signatures.update(s.signature(a,e) for a in offered)
        s.evaluate_review(0,e,1)
        self.assertFalse(s.active_agendas);self.assertEqual(s.agenda_stats['proposed'],0)
    def test_sustained_trade_not_a_two_turn_quest(self):
        c,w,s,e=self.model(trade_mode='sustained')
        a=Agenda(0,'commercial','trade',1,.4,1,5,agreed=True)
        s.active_agendas[0,'commercial']=a
        s.last_delivery.clear();s.last_delivery[1,0,'oil']=.5
        s.observe(e,2);s.observe(e,3)
        self.assertIn((0,'commercial'),s.active_agendas)
        self.assertNotIn((0,'commercial'),s.service_tokens)
        s.observe(e,4);s.observe(e,5)
        self.assertNotIn((0,'commercial'),s.active_agendas)
        self.assertIn((0,'commercial'),s.service_tokens)
    def test_external_lapse_not_betrayal(self):
        c,w,s,e=self.model(trade_mode='sustained',reward_timing='upfront')
        s.active_agendas[0,'commercial']=Agenda(0,'commercial','trade',1,9.,1,3,agreed=True)
        s.service_tokens[0,'commercial']=3
        s.observe(e,2);s.observe(e,3)
        self.assertEqual(s.agenda_stats['commercial_lapse'],1)
        self.assertEqual(s.agenda_stats['breached'],0)
        self.assertNotIn((0,'commercial'),s.service_tokens)
    def test_initiation_breaks_trade_not_defense(self):
        c,w,s,e=self.model(trade_mode='sustained',reward_timing='upfront')
        a=Agenda(0,'commercial','trade',1,.4,1,7,agreed=True)
        s.active_agendas[0,'commercial']=a;s.service_tokens[0,'commercial']=7
        s.turn_events=[dict(event='battle',actor=1,defender=0),dict(event='battle',actor=0,defender=1)]
        s.resolve_betrayals(2,{})
        self.assertIn((0,'commercial'),s.active_agendas)
        s.turn_events=[dict(event='battle',actor=0,defender=1)]
        s.resolve_betrayals(3,{})
        self.assertEqual(s.agenda_stats['commercial_betrayal'],1)
        self.assertNotIn((0,'commercial'),s.service_tokens)
    def test_all_modes(self):
        for mode in ('none','static','passive','directional','pledge'):
            c,w,s,e=self.model(politics_model=mode)
            h,s=run(c,w,s);self.assertEqual(len(h),c.rounds)
            self.assertLessEqual(s.agenda_stats['completed']+s.agenda_stats['expired'],s.agenda_stats['accepted']+s.agenda_stats['tracked'])
            self.assertTrue(all(0<=v<=1 for v in s.will))
if __name__=='__main__':unittest.main()

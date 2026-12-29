import unittest
from cards import *
class CardTests(unittest.TestCase):
    def model(self,mode='C',**kw):
        c=minimal_config(4,3,3,'continental',True,fixed=True,**kw);w=make_hex_world(c);s=CardGame(c,w,MODES[mode]);e=E.economic(w,1,True,s)
        return c,w,s,e
    def test_positive_cost_floor_and_bad_config(self):
        with self.assertRaises(ValueError):CardRules(min_cost=0)
        with self.assertRaises(ValueError):CardRules(offer_every=0)
        a=Action(4,3.6,1,'industry',0,'standard');c=Card(0,0,10000)
        self.assertAlmostEqual(total_cost(MODES['C'],Card(0,0,0),a),3.6*.8)
        self.assertAlmostEqual(total_cost(replace(MODES['C'],upgrade_step=.2),c,a),3.6*.65)
    def test_preview_no_draw(self):
        c,w,s,e=self.model();d=s.decks[0]
        for _ in range(5):s.raw(0,e,1)
        self.assertEqual(d.last_begin,0);self.assertEqual(len(d.cards),6)
    def test_draw_and_offer_at_most_once(self):
        c,w,s,e=self.model('A');d=s.decks[0];base=s.raw(0,e,1)
        d.begin(s,0,e,1,base);hand=list(d.hand);size=len(d.cards)
        for _ in range(5):d.begin(s,0,e,1,base)
        self.assertEqual(hand,d.hand);self.assertEqual(size,len(d.cards));self.assertEqual(d.stats['offers'],1)
        self.assertEqual(len(set(d.hand+d.draw+d.discard)),len(d.cards))
    def test_installment_pauses_no_free_completion(self):
        c,w,s,e=self.model();d=s.decks[0];a=next(a for a in s.raw(0,e,1) if a.kind=='industry')
        p=Project(Card(100,0),a,1,2,2.,1.,1,('industrial',));d.projects=[p]
        ee=dict(e);ee['by']=[dict(q) for q in e['by']];ee['by'][0]['capacity']=0.
        rem,done,spend,ids=s._installments(0,ee,2,s.raw(0,e,1))
        self.assertEqual(spend,0);self.assertFalse(done);self.assertEqual(p.paid,1);self.assertEqual(d.stats['paused'],1)
    def test_completed_project_paid_and_card_not_reused(self):
        c,w,s,e=self.model();d=s.decks[0];a=next(a for a in s.raw(0,e,1) if a.kind=='industry')
        card=d.cards[0];p=Project(card,a,1,2,2.,1.,1,('industrial',));d.projects=[p]
        done,starts,paid,cash,stocks=s._plan(0,e,2,s.raw(0,e,2))
        self.assertIn(card.id,[k for _,_,k,event,_,_ in s.project_log if event=='completed'])
        self.assertTrue(any(x.kind==a.kind and x.target==a.target and x.cost==0 for x in done))
        self.assertNotIn(card.id,[x.card.id for x in starts])
        self.assertAlmostEqual(p.paid,p.total)
    def test_loss_no_refund(self):
        c,w,s,e=self.model();d=s.decks[0];a=next(a for a in s.raw(0,e,1) if a.kind=='industry')
        d.projects=[Project(d.cards[0],a,1,2,2.,1.,1,('industrial',))]
        gold=w.nations[0].gold;w.sites[a.target].owner=1
        rem,done,spend,ids=s._installments(0,e,2,[])
        self.assertFalse(done);self.assertFalse(d.projects);self.assertEqual(d.stats['lost'],1)
        self.assertEqual(gold,w.nations[0].gold);self.assertEqual(rem,e['by'][0]['capacity'])
    def test_shared_org_limit(self):
        c,w,s,e=self.model();d=s.decks[0];base=s.raw(0,e,1)
        # Two overlapping tasks need the same industrial organization;
        # one held task cannot create an additional industrial slot.
        a=next(a for a in base if a.kind=='industry')
        d.projects=[Project(d.cards[0],a,1,3,3.,1.,1,('industrial','transport'))]
        _,starts,_,_,_=s._plan(0,e,2,base)
        self.assertTrue(all('industrial' not in p.orgs and 'transport' not in p.orgs for p in starts))
    def test_plan_order_invariance(self):
        def plan(order):
            c,w,s,e=self.model()
            base=[s.raw(i,e,1) for i in range(c.actors)];out={}
            for i in order:
                acts,starts,paid,cash,stocks=s._plan(i,e,1,base[i])
                out[i]=([(a.kind,a.target,a.item,a.unit) for a in acts],[(p.card.template,p.action.target) for p in starts],paid,cash)
            return out
        self.assertEqual(plan([0,1,2]),plan([2,1,0]))
    def test_specialized_recipe_not_baseline_permission(self):
        c,w,s,e=self.model()
        s.decks[0].rules=replace(s.decks[0].rules,specialize=True)
        self.assertFalse(any(a.kind=='industry' and a.item in FAMILIES for a in s.raw(0,e,1)))
        self.assertTrue(any(a.item in FAMILIES for a in s.specialized(0,e,1)))
        self.assertFalse(any(i==0 for i,_ in s.know))
    def test_stock_charge_not_negative(self):
        c,w,s,e=self.model('C_stock',rounds=12);h,s,cr=run_reference(c,w,s)
        self.assertTrue(all(t.stock[p]>=-EPS for t in w.sites for p in GOODS))
        self.assertTrue(all(d.stats['started']*.2+EPS>=sum(d.material_spent.values()) for d in s.decks))
    def test_no_card_control_matches_reference(self):
        c=minimal_config(3,3,3,'continental',False,fixed=True,rounds=13)
        h,_,_=run_reference(c)
        w=make_hex_world(c);s=CardGame(c,w,MODES['control']);hh,s,_=run_reference(c,w,s)
        self.assertEqual([z['scores'] for z in h],[z['scores'] for z in hh])
    def test_campaign_ledger_and_project_counts(self):
        for mode in ('A','B','C','D','E','F','C_stock'):
            c=minimal_config(2,3,3,'continental',False,fixed=True,rounds=16);w=make_hex_world(c);s=CardGame(c,w,MODES[mode])
            h,s,cr=run_reference(c,w,s)
            self.assertTrue(all(x['paid']+x['ordinary']<=x['gross']+x['procure']+EPS for x in s.audit))
            self.assertTrue(all(x['national']<=c.slots for x in s.card_choices))
            for d in s.decks:
                self.assertEqual(d.stats['started'],d.stats['completed']+d.stats['lost']+d.stats['invalidated']+d.stats['cancelled']+len(d.projects))
                self.assertTrue(all(p.paid<=p.total+EPS for p in d.projects))
    def test_immediate_project_completed_once(self):
        c=minimal_config(1,3,3,'continental',False,fixed=True,rounds=13);w=make_hex_world(c);s=CardGame(c,w,replace(MODES['A'],duration_override=1,specialize=True))
        h,s,cr=run_reference(c,w,s)
        self.assertGreater(sum(d.stats['started'] for d in s.decks),0)
        self.assertEqual(sum(d.stats['started'] for d in s.decks),sum(d.stats['completed'] for d in s.decks))
if __name__=='__main__':unittest.main()

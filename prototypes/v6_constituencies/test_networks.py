import unittest
from embedded import *

class TestNetworks(unittest.TestCase):
    def model(self,embedded=None,**kw):
        c=config(1,2,3,'continental',support_mode='none',**kw)
        if embedded is not None:c=EmbeddedConfig(**vars(c),authority=embedded)
        w=make_hex_world(c);s=(Networks if embedded is None else Embedded)(c,w)
        e=E.economic(w,1,True,s);s.observe(e,1)
        return c,w,s,e
    def test_no_agendas(self):
        c,w,s,e=self.model()
        self.assertFalse(s.active_agendas);self.assertFalse(s.service_tokens)
    def test_preview_does_not_advance_network(self):
        c,w,s,e=self.model();old=s.memory.copy();h=len(s.net_history)
        for _ in range(3):s.options(0,e,1)
        self.assertEqual(old,s.memory);self.assertEqual(h,len(s.net_history))
    def test_interest_only_changes_preference(self):
        c,w,s,e=self.model()
        original={s.key_action(x):(x.cost,x.cash) for x in s.legal_options(0,e,1)}
        changed={s.key_action(x):(x.cost,x.cash) for x in s.options(0,e,1)}
        self.assertEqual(original,changed)
    def test_local_network_no_remote(self):
        c,w,s,e=self.model();cap=w.nations[0].capital
        target=next(t.id for t in E.owner_sites(w,0) if t.id!=cap)
        s.potential={(0,cap,'industrial'):10.};s.components={(0,cap):cap,(0,target):target}
        self.assertFalse(s.candidates(0,Action(4,3,1,'industry',target),1))
    def test_memory_lost_when_site_lost(self):
        c,w,s,e=self.model();cap=w.nations[0].capital
        key=(0,cap,'industrial');s.memory[key]=100.;w.sites[cap].owner=1
        e=E.economic(w,2,True,s);s.derive(e,2)
        self.assertNotIn(key,s.memory)
    def test_forced_outage_does_not_withdraw(self):
        c,w,s,e=self.model(cooperation='relationship');s.partner[0]=1
        s.turn_events=[];s.track_relationships(2,{})
        self.assertFalse(s.withdrawn)
    def test_own_sanction_withdraws_not_other_party(self):
        c,w,s,e=self.model(cooperation='relationship');s.partner={0:1,1:0}
        s.turn_events=[dict(event='sanction',actor=0,target=1)];s.track_relationships(2,{})
        self.assertEqual(s.withdrawn,{0:1})
    def test_public_institution_physically_vulnerable(self):
        c,w,s,e=self.model(embedded='public');cap=w.nations[0].capital
        s.institutions[0,'commercial']=(cap,2);s.authority[0,'commercial']='public'
        self.assertFalse(s.institution_ready(0,'commercial',1))
        self.assertTrue(s.institution_ready(0,'commercial',2))
        w.sites[cap].owner=1
        self.assertFalse(s.institution_ready(0,'commercial',2))
    def test_delegated_readiness_does_not_create_orders(self):
        c,w,s,e=self.model(embedded='delegated');cap=w.nations[0].capital
        s.institutions[0,'military']=(cap,1);s.authority[0,'military']='delegated'
        s.potential={(0,cap,'land'):10.}
        self.assertTrue(s.institution_ready(0,'military',1))
        s.potential.clear()
        self.assertFalse(s.institution_ready(0,'military',1))
        self.assertEqual(s.efficiency(0,'military',e,1),0.)
        self.assertFalse(s.service_offer)
    def test_public_paid_more(self):
        c,w,s,e=self.model(embedded='public');out=s.legal_options(0,e,1)
        academies=[x for x in out if x.kind=='academy']
        self.assertTrue(academies)
        self.assertTrue(all(abs(x.cost-3.1)<1e-6 and abs(x.cash-1.3)<1e-6 for x in academies))
    def test_legacy_no_new_readiness_rule(self):
        c,w,s,e=self.model(embedded='legacy');cap=w.nations[0].capital
        s.institutions[0,'commercial']=(cap,1);s.potential.clear()
        self.assertTrue(s.institution_ready(0,'commercial',1))

if __name__=='__main__':unittest.main()

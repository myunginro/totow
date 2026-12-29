import unittest
from play import *
from contracts import ContractGame,fixture
from present import group
class PlayerlabTests(unittest.TestCase):
    def test_contract_target_completeness(self):
        for mode in ('J','H'):
            for offer in (3,8):
                expected,actual=fixture(mode,ContractGame,offer)
                self.assertTrue(expected);self.assertEqual(expected,actual)
    def test_no_specialist_wrapping_and_lock(self):
        c=minimal_config(34,4,4,'corridor',True,('industrial','fortress','maneuver','commercial'),fixed=True,rounds=22)
        s=ContractGame(c,make_hex_world(c),MODE['H'])
        s.tick(1);e=E.economic(s.w,1,False,s);raw=s.raw(0,e,1)
        s.offer_hand[0]=[3,8];s.temp[0]={IDS['drilling']}
        v=s.variants(0,raw,e,1,s.known[0])
        self.assertFalse(any(a.kind=='facility' and is_offer(k) for a,k,rd in v))
        same=[a for a,k,rd in v if a.kind=='extract' and a.target==next(x.target for x,_,_ in v if x.kind=='extract')]
        self.assertGreater(len({x.item for x in same}),1)
        self.assertEqual(len({s.key_action(x) for x in same}),1)
    def test_group_lossless(self):
        z=run('land','H',{},5);g=group(z)
        ids=[o['id'] for h in g for t in h['sites'] for o in t['variants']]
        self.assertEqual(sorted(ids),sorted(o['id'] for o in z['options']))
    def test_agent_replay(self):
        for case in ('land','sea'):
            for mode in MODE:
                p=ROOT/(case+'_'+mode+'_result.json')
                d=json.loads(p.read_text())
                choices={int(k):v for k,v in d['requested'].items()}
                new=run(case,mode,choices)
                self.assertEqual(new['score'],d['score'])
                self.assertEqual(new['realized'],{int(k):v for k,v in d['realized'].items()})
                self.assertTrue(all(set(v)<=set(choices[k]) for k,v in new['realized'].items()))
if __name__=='__main__':unittest.main()

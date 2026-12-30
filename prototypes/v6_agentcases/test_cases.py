import unittest,json
from pathlib import Path
import case as C
class CaseTests(unittest.TestCase):
    def test_matched_public_opening(self):
        for name in C.CASES:
            a=C.run(name,'G',{})['request']['state'];b=C.run(name,'C',{})['request']['state']
            for k in ('cash','power','short','imports','will','sites','standing','public_rivals','wallet'):
                self.assertEqual(a[k],b[k])
    def test_invalid_input_not_accepted(self):
        with self.assertRaises(ValueError):C.run('importer','V',{'1-deck':{'add':[3,3,3,3,3,3]}})
        with self.assertRaises(ValueError):C.run('importer','G',{'1-order':{'order':999999}})
    def test_exact_replay(self):
        for p in sorted((C.ROOT/'runs').glob('*/outcome.json')):
            saved=json.loads(p.read_text());fresh=C.run(saved['case'],saved['mode'],saved['answers'])
            for k in ('score','rank','power','readiness','history','requests','realized','holds','verified'):
                self.assertEqual(saved[k],json.loads(json.dumps(fresh[k])),(p,k))
            self.assertTrue(all(fresh['verified'].values()))
            self.assertLess(max(fresh['cap_error'],fresh['stock_error']),1e-6)
    def test_visibility_hold_and_deck(self):
        for p in sorted((C.ROOT/'runs').glob('*/outcome.json')):
            z=json.loads(p.read_text())
            for req in z['requests']:
                if req['kind']!='national planning':continue
                s=req['state'];offers={x['id'] for x in s['offers']};known={x['id'] for x in s['known']}
                self.assertFalse(offers&known)
                if z['mode']=='G':self.assertFalse(offers)
                else:self.assertLessEqual(len(offers),3)
                if z['mode']=='V':self.assertTrue(offers<=set(s['portfolio']));self.assertLessEqual(len(s['portfolio']),6)
                if s['carried'] is not None:self.assertNotIn(s['carried'],req['may_hold'])
                self.assertTrue(all(x['k'] in offers for x in req['menu'] if x['temp']))
if __name__=='__main__':unittest.main()

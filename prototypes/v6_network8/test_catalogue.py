import json,unittest
from catalogue import *
class TestCatalogue(unittest.TestCase):
    def test_all(self):
        for mode in ('core','public'):
            rows=list(map(json.loads,(Path(__file__).parent/(mode+'.jsonl')).read_text().splitlines()))
            self.assertEqual(len(rows),12)
            for x in rows:
                self.assertLess(max(x['cap_error'],x['stock_error'],x['roster_error']),1e-6)
                for _,d in x['market']:self.assertAlmostEqual(sum(d),0.,places=6)
                self.assertFalse(any(k>=13 for w in x['windows'] for k in w['offer']))
                if mode=='core':self.assertFalse(any(d['kind']=='facility' for d in x['decisions']))
                else:self.assertFalse(any(d['rd'] and d['k']>=13 for d in x['decisions']))
                for d in x['decisions']:
                    if d['kind']=='facility':self.assertTrue(d['work']>0 and d['cash']>0)
                for z in x['reserve']:self.assertTrue(-EPS<=z['actual']<=z['nominal']+EPS)
    def test_manifest(self):
        x=json.loads((Path(__file__).parent/'starter_manifest.json').read_text())
        self.assertEqual([d['id'] for d in x['designs']],list(range(len(CAT))))
        self.assertEqual([d['id'] for d in x['designs'] if d['available_in_native_catalogue']],list(range(22)))
        self.assertEqual(sum(d['alpha_status']=='core' for d in x['designs']),13)
if __name__=='__main__':unittest.main()

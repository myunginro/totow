import unittest,random
from aftermath import *
class TestAftermath(unittest.TestCase):
    def test_loss_conservation(self):
        a=make_roster('line',3,1,1);old=a.raw_strength();a.apply_losses(.8,random.Random(1))
        self.assertAlmostEqual(a.raw_strength(),old*.2)
    def test_wiped_components(self):
        a=make_roster('mobile',3,1,1);a.apply_losses(1,random.Random(1));self.assertAlmostEqual(a.raw_strength(),0)
        self.assertLess(max(u.strength for u in a.units),1e-8)
    def test_no_teleport(self):
        a=make_roster('mobile',3,1,1);d=make_roster('line',3,.3,1)
        x=aftermath(a,d,.3,False,.45,available=1)
        self.assertEqual(x['retreat'],1);self.assertEqual(x['state'],'blocked');self.assertLessEqual(x['advance'],1)
    def test_no_automatic_exploitation(self):
        a=make_roster('mobile',3,1,1);d=make_roster('line',3,.3,1)
        x=aftermath(a,d,.3,False,.45,exploit=False)
        self.assertEqual(x['advance'],1)
    def test_mobile_supply(self):
        a=make_roster('mobile',3,1,1);b=make_roster('mobile',3,1,.2)
        x=aftermath(a,make_roster('line',3,.3,1),.3,False,.45)
        y=aftermath(b,make_roster('line',3,.3,1),.3,False,.45)
        self.assertGreater(x['advance'],y['advance'])
    def test_no_artillery_occupation(self):
        a=make_roster('guns',3,1,1);d=make_roster('line',3,.3,1)
        self.assertEqual(aftermath(a,d,.3,False,.45)['advance'],0)
if __name__=='__main__':unittest.main()

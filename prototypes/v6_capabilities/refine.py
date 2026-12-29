"""Selective scheduling, usable initial-factory retrofit, and softer sector variants."""
from sweep import *
for arch,cap in product(('A2','C2','G'),('generic','elastic','soft')):
    MODES[f'{arch}_{cap}_major']=replace(Rules(arch,cap),major_only=True,implicit_retrofit=True)
for cap in ('generic','soft','elastic'):
    MODES[f'G_{cap}_initial']=replace(Rules('G',cap),implicit_retrofit=True)
for arch in ('A2','C2','G'):
    MODES[f'{arch}_major_free']=Rules(arch,'generic','free',major_only=True,implicit_retrofit=True)
    MODES[f'{arch}_major_uncertain']=Rules(arch,'generic','uncertain',major_only=True,implicit_retrofit=True)
MODES['A2_major_hand5']=Rules('A2','generic',major_only=True,implicit_retrofit=True,hand=5)
def main():
    modes=[k for k in MODES if k.endswith('_major') or k.endswith('_initial') or '_major_' in k]+['baseline','scheduled_baseline','A2_generic','C2_generic','G_generic']
    with ProcessPoolExecutor(max_workers=4) as pool:
        batch(pool,'refine',[(s,m,k,False,False,False) for s,m,k in product(range(6),('frontier','developed'),modes)],['mode'])
        # Holdout seeds plus a maritime/6 player map, no tuned parameters.
        shortlist=['baseline','A2_generic_major','C2_generic_major','G_generic_major','G_elastic_major','G_soft_major','G_major_uncertain','A2_major_hand5']
        batch(pool,'holdout',[(s,m,k,False,False,False) for s,m,k in product(range(10,14),MAPS,shortlist)],['mode'])
if __name__=='__main__':main()

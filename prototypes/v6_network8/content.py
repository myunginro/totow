"""Generate shared alpha content manifest from existing executable designs.
Printed costs are base quotes, not guarantees; no new mechanics.
"""
from prepared import *
from vertical import DESIGNS
from formation import TYPES,RECIPES
s=build(801,'developed',['A']*4,1,'none',cls=PreparedLab,rounds=26,bundle_variant='M',firm=True)
base=json.loads((Path(__file__).parent.parent/'v6_integrated3'/'starter_designs.json').read_text())
prereq={'tools':'working plant','assembly':'working plant','irrigation':'food deposit > .35 and extraction > .10','drilling':'oil deposit > .35 and extraction > .10','oreworks':'ore deposit > .35 and extraction > .10','terminal':'link and adjacent land edge','port':'coast, link and adjacent sea edge','depot':'existing warehouse','dock':'coast, link and working plant','bureau':'link','institute':'working plant or population >= 1'}
actions={'industry':'Build/retrofit paid physical recipe. Basic standard available without specialist.',
'extract':'Paid local extraction increase or bulk extraction. Requires real deposit and remaining extractable capacity.',
'link':'Paid link upgrade; rail targets land connection, port targets sea connection. Bulk upgrade still paid.',
'warehouse':'Store raw materials and manufactured equipment at the site; no automatic delivery.',
'office':'Physical commercial site, real commercial service rather than shipment VP.'}
for d in base['designs']:
    k=d['id'];c=CAT[k];assert (c.name,c.kind,c.item)==(d['name'],d['kind'],d['item'])
    d['alpha_status']='core' if k<13 else 'experimental engineering' if k<22 else 'excluded from native candidates'
    d['available_in_native_catalogue']=k in s.catalog(0)
    if c.kind=='industry':
        d['inputs_per_full_output']=E.recipes(s.w.rules)[c.item]
    if c.kind in actions:d['physical_effect']=actions[c.kind]
    if c.kind=='facility':
        f=DESIGNS[k-13]
        d['physical_effect']=f.detail;d['prerequisite']=prereq[c.item]
        d['base_project']={'work':f.cost,'cash':f.cash,'checkpoints':f.duration,'quote_modifiers':'existing national profile, bundle, contextual terms and local credit'}
        d['recurring_cash']=s.rule(0).maintenance_cash
        d['limits']='Existing owned, integrated site; condition > .32; free facility slot; no duplicate. Active prerequisites and payment needed to operate.'
base['status']='V6 alpha manifest, no new effect or fixed final prices; experimental engineering not default'
base['shared']={'raw_goods':list(GOODS),'manufactured_goods':list(PRODUCTS),
 'baseline_recipe':E.recipes(s.w.rules)['standard'],'reserve_space_per_warehouse_per_good':s.w.rules.reserves,
 'max_stock_draw_per_warehouse_per_good':s.w.rules.reserve_rate,
 'offers':'Every third checkpoint from R2, up to two unknown designs; one eligible unused offer may carry for one interval. Temporary build or occasional accelerated paid research. Essential ordinary actions independent.',
 'formation_attributes':['attack','holding','support','mobility','fuel','recruitment cost'],
 'formation_types':TYPES,'formation_templates':RECIPES}
(Path(__file__).parent/'starter_manifest.json').write_text(json.dumps(base,indent=2)+'\n')

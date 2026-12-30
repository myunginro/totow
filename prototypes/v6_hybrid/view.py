import json,sys
from pathlib import Path
q=json.loads(Path(sys.argv[1]).read_text());s=q['state'];print({k:v for k,v in s.items() if k not in ('sites','units','prior_jobs','funded_jobs','prior_orders','research_history')})
print('JOBS',s['prior_jobs'],s['funded_jobs'],'RECENT',s['prior_orders'],'R&D',s['research_history'])
for t in s['sites']:
 print('SITE',t['id'],t['plant'],t['recipes'],'geo',t['geology'],'extract',t['extract'],'damage',t['damage'],'short',t['region_short'],'routes',[(x['to'],x['owner'],x['kind'],x['used'],x['cap']) for x in t['routes']])
print('UNITS',s['units'])
for a in q['menu']:
 print(a['key'],a['access'],a['design'] or '',f"work={a['work']}/{a['first']} cash={a['cash']} t={a['phases']} {a['sector']}",str(a['detail'])[:150])
print('HOLD',q['may_hold'])

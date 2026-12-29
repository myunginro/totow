from play import *
rows=[]
for scenario in ['land','sea']:
    for mode in MODE:
        a=json.loads((ROOT/(scenario+'_'+mode+'_result.json')).read_text()); b=run(scenario,mode,{})
        rows.append(dict(scenario=scenario,mode=mode,agent_score=a['score'],baseline_score=b['score'],agent_rank=a['rank'],baseline_rank=b['rank'],agent_readiness=a['readiness'],baseline_readiness=b['readiness'],agent_power=a['power'],baseline_power=b['power'],agent_will=a['final_will'],baseline_will=b['final_will'],requested=sum(map(len,a['requested'].values())),realized=sum(map(len,a['realized'].values())),agent_assets=sum(map(len,a['assets'].values())),baseline_assets=sum(map(len,b['assets'].values()))))
with open(ROOT/'agent_comparison.csv','w',newline='') as f:w=csv.DictWriter(f,fieldnames=list(rows[0]));w.writeheader();w.writerows(rows)
print(*rows,sep='\n')

// Pure decision oracle with SYNTHETIC forecasts, not game balance evidence.
function selectPlan({actors,focus,scenarios,plans,policy="expected",risk=.25}) {
 if(!Number.isInteger(actors)||actors<2||!Number.isInteger(focus)||focus<0||focus>=actors||!Array.isArray(scenarios)||!scenarios.length)throw Error("invalid actors/scenarios");
 if(!["expected","downside","minimax-regret"].includes(policy)||!Number.isFinite(risk)||risk<0||risk>1)throw Error("invalid policy");
 const ids=new Set(),weights=scenarios.map(s=>{if(!s.id||!Number.isFinite(s.weight)||s.weight<=0||!Number.isInteger(s.end)||s.end<1||ids.has(s.id))throw Error("invalid scenario");ids.add(s.id);return s.weight;});
 let sw=weights.reduce((a,b)=>a+b,0);const seen=new Set(),rejected=[],valid=[];
 for(const p of plans){
  if(!p.id||seen.has(p.id))throw Error("duplicate plan");seen.add(p.id);
  if(p.legal!==true||p.affordable!==true||p.consentRequired&&p.consent!==true||p.routeRequired&&p.route!==true){rejected.push({id:p.id,reason:"illegal/unfunded/unagreed"});continue;}
  const margins=[];
  for(const s of scenarios){const f=p.forecasts?.[s.id];if(!f||f.end!==s.end||!Array.isArray(f.scores)||f.scores.length!==actors||f.scores.some(x=>!Number.isFinite(x)))throw Error("forecast horizon/state mismatch");margins.push(f.scores[focus]-Math.max(...f.scores.filter((_,i)=>i!==focus)));}
  const expected=margins.reduce((a,v,i)=>a+v*weights[i]/sw,0);
  valid.push({id:p.id,margins,expected,worst:Math.min(...margins)});
 }
 if(!valid.length)return {selected:null,valid:[],rejected};
 const best=scenarios.map((_,i)=>Math.max(...valid.map(p=>p.margins[i])));
 for(const p of valid){p.maxRegret=Math.max(...p.margins.map((v,i)=>best[i]-v));p.utility=policy==="expected"?p.expected:policy==="downside"?(1-risk)*p.expected+risk*p.worst:-p.maxRegret;}
 // deterministic tie-break by expected, worst, then stable semantic ID.
 valid.sort((a,b)=>b.utility-a.utility||b.expected-a.expected||b.worst-a.worst||(a.id<b.id?-1:a.id>b.id?1:0));
 return {selected:valid[0].id,valid,rejected};
}
function test() {
 const scenarios=[{id:"normal",weight:2,end:24},{id:"cut",weight:1,end:24},{id:"resist",weight:1,end:22}];
 const plan=(id,arrays,extras={})=>({id,legal:true,affordable:true,forecasts:Object.fromEntries(scenarios.map((s,i)=>[s.id,{end:s.end,scores:arrays[i]}])),...extras});
 const cases=[
 {id:"importer",focus:0,plans:[plan("refit",[[29,25,27,26],[28,25,27,26],[26,25,27,26]]),plan("firm",[[32,26,27,26],[19,25,27,26],[24,25,27,26]]),plan("capture",[[31,21,33,26],[22,22,32,26],[20,22,31,26]]),plan("reserve",[[30,25,27,26],[29,25,27,26],[25,25,27,26]])],expect:"reserve"},
 {id:"exporter",focus:0,plans:[plan("build",[[29,28,27,26],[25,28,27,26],[27,28,27,26]]),plan("commercial",[[33,28,30,26],[29,28,27,26],[30,28,27,26]]),plan("war",[[31,21,34,26],[24,23,32,26],[24,22,30,26]])],expect:"commercial"},
 {id:"border",focus:0,plans:[plan("repair_defend",[[30,27,28,25],[28,27,28,25],[28,27,27,25]]),plan("annex",[[33,23,30,25],[24,22,29,25],[23,22,28,25]]),plan("peace",[[29,29,28,25],[26,30,28,25],[24,29,28,25]])],expect:"repair_defend"},
 {id:"third_party",focus:0,plans:[plan("attack",[[32,19,35,25],[30,19,34,25],[29,19,33,25]]),plan("develop",[[31,29,30,25],[30,29,30,25],[29,29,30,25]])],expect:"develop"},
 {id:"consent",focus:0,plans:[plan("unagreed",[[50,20,20,20],[50,20,20,20],[50,20,20,20]],{consentRequired:true,consent:false}),plan("no_route",[[50,20,20,20],[50,20,20,20],[50,20,20,20]],{routeRequired:true,route:false}),plan("unfunded",[[50,20,20,20],[50,20,20,20],[50,20,20,20]],{affordable:false}),plan("legal",[[25,24,24,24],[25,24,24,24],[25,24,24,24]])],expect:"legal"}
 ];
 let n=0;const assert=(x,m)=>{if(!x)throw Error(m);n++};const records=[];
 for(const c of cases){
  const request={actors:4,focus:c.focus,scenarios,plans:c.plans};
  const snapshot=JSON.stringify(request);const a=selectPlan({...request,policy:"downside"});
  assert(a.selected===c.expect,c.id+JSON.stringify(a));assert(JSON.stringify(request)===snapshot,"immutability");
  for(const p of ["expected","downside","minimax-regret"]){
   const x=selectPlan({...request,policy:p});
   const y=selectPlan({...request,plans:[...c.plans].reverse(),policy:p});
   assert(JSON.stringify(x.valid)===JSON.stringify(y.valid)&&x.selected===y.selected,"order");
   records.push({case:c.id,policy:p,selected:x.selected,plans:x.valid});
  }
 }
 // Same forecast under different visible scenario probabilities can rationally change choices.
 const a=plan("aggressive",[[40,25,27,26],[18,25,27,26],[18,25,27,26]]);
 const b=plan("safe",[[29,25,27,26],[29,25,27,26],[27,25,27,26]]);
 assert(selectPlan({actors:4,focus:0,scenarios:[{...scenarios[0],weight:8},scenarios[1],scenarios[2]],plans:[a,b]}).selected==="aggressive","visible high opportunity");
 assert(selectPlan({actors:4,focus:0,scenarios:[scenarios[0],{...scenarios[1],weight:8},scenarios[2]],plans:[a,b]}).selected==="safe","visible high risk");
 const invalid=[{...b,forecasts:{...b.forecasts,normal:{end:25,scores:[1,2,3,4]}}},{...b,forecasts:{...b.forecasts,normal:{end:24,scores:[1,2,3]}}}];
 for(const p of invalid){let threw=false;try{selectPlan({actors:4,focus:0,scenarios,plans:[p]})}catch{threw=true}assert(threw,"invalid forecast");}
 assert(selectPlan({actors:4,focus:0,scenarios,plans:[{...b,legal:false}]}).selected===null,"no eligible plan");
 return {assertions:n,records};
}
console.log(JSON.stringify(test(),null,2));

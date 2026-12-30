// Isolated prototype: normalized maintenance allocator, not Python game integration.
// Invoke as node maintenance_allocator.mjs (or equivalent JS runtime).
function allocate(elements,supply,mode="proportional") {
 const weights={rifle:.8,cavalry:.8,engineer:1,artillery:1.3,mechanized:1.3,armor:1.4,fleet:1};
 if(!Number.isFinite(supply)||supply<0||supply>1)throw Error("invalid supply");
 if(!["proportional","front","heavy"].includes(mode))throw Error("invalid mode");
 let M=0,weighted=0;
 for(const e of elements){if(!Object.hasOwn(weights,e.kind)||!Number.isFinite(e.strength)||e.strength<0)throw Error("invalid element");M+=e.strength;weighted+=e.strength*weights[e.kind];}
 let budget=M*supply;
 const a=elements.map(e=>({...e,demand:weighted?M*e.strength*weights[e.kind]/weighted:0,amount:0}));
 const primary=mode==="front"?["rifle","engineer","cavalry"]:["artillery","mechanized","armor"];
 const groups=mode==="proportional"?[a]:[a.filter(e=>primary.includes(e.kind)),a.filter(e=>!primary.includes(e.kind))];
 for(const g of groups){const d=g.reduce((x,e)=>x+e.demand,0),q=Math.min(budget,d); for(const e of g)e.amount=d?q*e.demand/d:0; budget-=q}
 return a.map(e=>({...e,fit:e.demand?.55+.45*(e.amount/e.demand):0}));
}
function runTests(){
 let n=0;
 const assert=(b,m)=>{if(!b)throw Error(m);n++};
 const eps=1e-9;
 const roster=[{kind:"rifle",strength:1},{kind:"engineer",strength:.2},{kind:"artillery",strength:.8},{kind:"armor",strength:.9}];
 const cases=[[],roster,[{kind:"fleet",strength:1}],roster.map(e=>({...e,strength:0})),roster.map((e,i)=>({...e,strength:e.strength*(i/3)}))];
 for(const elements of cases)for(const supply of [0,.01,.25,.5,.75,1])for(const mode of ["proportional","front","heavy"]){
  const snapshot=JSON.stringify(elements),result=allocate(elements,supply,mode),mass=elements.reduce((x,e)=>x+e.strength,0);
  assert(Math.abs(result.reduce((x,e)=>x+e.amount,0)-mass*supply)<eps,"budget");
  assert(result.every(e=>e.amount>=-eps&&e.amount<=e.demand+eps),"bounds");
  assert(result.every(e=>e.demand===0?e.fit===0:e.fit>=.55-eps&&e.fit<=1+eps),"fit");
  assert(Math.abs(result.reduce((x,e)=>x+e.demand,0)-mass)<eps,"demand");
  assert(JSON.stringify(elements)===snapshot,"input immutability");
  assert(JSON.stringify(result)===JSON.stringify(allocate(elements,supply,mode)),"replay");
  const reversed=allocate([...elements].reverse(),supply,mode).reverse();
  assert(result.every((e,i)=>Math.abs(e.fit-reversed[i].fit)<eps),"role order");
  if(mode==="proportional")assert(result.every(e=>!e.demand||Math.abs(e.fit-(.55+.45*supply))<eps),"scalar parity");
 }
 for(const [e,s,m] of [[roster,-1,"front"],[roster,1.1,"heavy"],[[{kind:"unknown",strength:1}],.5,"front"],[[{kind:"rifle",strength:-1}],.5,"front"],[roster,.5,"bad"]]){
 let threw=false;try{allocate(e,s,m)}catch{threw=true}assert(threw,"invalid rejected")}
 const report=Object.fromEntries(["proportional","front","heavy"].map(mode=>[mode,allocate(roster,.5,mode).map(e=>({kind:e.kind,fit:+e.fit.toFixed(3),amount:+e.amount.toFixed(3)}))]));
 return {assertions:n,cases:cases.length*6*3,sample:report}
}
console.log(JSON.stringify(runTests(),null,2));

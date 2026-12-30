// Isolated trial lifecycle; expects trusted applied solver records. NOT a trade solver.
// node compact_lifecycle.mjs
function bind(term,consents,preview,now){
 const keys=["id","seller","buyer","good","qty","price","duration","site"];
 const same=other=>other&&keys.every(k=>other[k]===term[k]);
 if(!same(consents[term.seller])||!same(consents[term.buyer]))return {status:"refused",reason:"consent"};
 if(!term.id||term.seller===term.buyer||!["food","ore","oil"].includes(term.good)||!Number.isFinite(term.qty)||term.qty<=0||term.qty>1.5||!Number.isFinite(term.price)||term.price<.1||term.price>3||!Number.isInteger(term.duration)||term.duration<3||term.duration>6)return {status:"refused",reason:"terms"};
 if(!preview.legal||!preview.noConflict||!Number.isFinite(preview.actual)||preview.actual<.5*term.qty)return {status:"refused",reason:"certification"};
 return {status:"trial",term:{...term},start:now,trialEnd:now+1,end:now+term.duration-1,last:now-1,actual:0,ledger:[]};
}
function checkpoint(s,r,record){
 if(!["trial","extended"].includes(s.status))return s;
 if(r!==s.last+1||r>s.end)throw Error("out-of-sequence checkpoint");
 if(!record||record.id!==s.term.id||record.seller!==s.term.seller||record.buyer!==s.term.buyer||record.good!==s.term.good||!Number.isFinite(record.actual)||record.actual<0||record.actual>s.term.qty+1e-9||record.paid!==true)throw Error("unmatched/unpaid ledger record");
 let next={...s,last:r,actual:s.actual+record.actual,ledger:[...s.ledger,{...record,r}]};
 if(r===s.trialEnd&&s.status==="trial"){next.status=next.actual+1e-9>=.75*s.term.qty?"extended":"lapsed";}
 if(r===s.end&&next.status==="extended")next.status="complete";
 return next;
}
function pactEnd(s,unrelatedEnd){
 const ownEnd=s.status==="trial"||s.status==="lapsed"?s.trialEnd:s.status==="refused"?-1:s.end;
 return Math.max(unrelatedEnd,ownEnd);
}
function tests(){
 let n=0;const assert=(b,m)=>{if(!b)throw Error(m);n++};
 const t={id:"T",buyer:1,seller:0,good:"oil",qty:1,price:1.2,duration:4,site:4},p={legal:true,noConflict:true,actual:.5},both={0:{...t},1:{...t}};
 let s=bind(t,both,p,7);
 assert(s.status==="trial"&&s.trialEnd===8&&s.end===10,"bind");
 assert(bind(t,{0:t},p,7).reason==="consent","unilateral");
 assert(bind(t,{0:t,1:{...t,price:1.21}},p,7).reason==="consent","exact");
 for(const changes of [{legal:false},{noConflict:false},{actual:.499},{actual:NaN}])assert(bind(t,both,{...p,...changes},7).reason==="certification","certificate");
 const rec=(actual,changes={})=>({id:t.id,buyer:1,seller:0,good:"oil",actual,paid:true,...changes});
 for(const a of [0,.1,.25,.5,.75,1])for(const b of [0,.1,.25,.5,.75,1]){
  const first=checkpoint(s,7,rec(a));assert(first.status==="trial","two checkpoints");
  assert(s.actual===0&&s.ledger.length===0,"immutability");
  const next=checkpoint(first,8,rec(b)),pass=a+b>=.75;
  assert(next.status===(pass?"extended":"lapsed"),"threshold");
  assert(Math.abs(next.actual-a-b)<1e-9,"delivery ledger");
  assert(pactEnd(next,5)===(pass?10:8),"own term");
  assert(pactEnd(next,13)===13,"preserve unrelated pact");
  if(pass){const third=checkpoint(next,9,rec(.2)),last=checkpoint(third,10,rec(.3));assert(last.status==="complete","end");assert(last.ledger.length===4,"ledger complete");}
  else assert(checkpoint(next,9,rec(1))===next,"lapse terminal");
 }
 for(const [r,record] of [[8,rec(.3)],[7,rec(-.1)],[7,rec(1.1)],[7,rec(.3,{paid:false})],[7,rec(.3,{id:"other"})],[7,rec(.3,{seller:2})],[7,rec(.3,{good:"ore"})]]){let threw=false;try{checkpoint(s,r,record)}catch{threw=true}assert(threw,"bad ledger rejected")}
 return {assertions:n,thresholdCombinations:36}
}
console.log(JSON.stringify(tests(),null,2));

// A year of selling the premium set, with and without two pre-launches. Run: node tools/year-plan.js
// Best-case assumptions, not a forecast. Unit costs come from premium-model.js.
const {BASE}=typeof require!=='undefined'?require('./premium-model.js'):{BASE:globalThis.BASE};
const A={start:8800,first:300,gifts:15,p1:89,p2:159,pre1:79,pre2:139,commShare:.5,comm:.15,adShare:.2,adCost:35,hold:.25,
 factory:n=>n>=3000?10.5:n>=1000?12:14,fixed:m=>m<4?80:m<8?400:800};
const PER=1+BASE.two, mix=(a,b)=>a*(1-BASE.two)+b*BASE.two, SHIP=mix(BASE.fee1,BASE.fee2);
const duty=n=>(A.factory(n)+BASE.box)*BASE.duty+BASE.freight+BASE.inbound, goods=n=>A.factory(n)+BASE.box, landed=n=>goods(n)+duty(n);
// d: orders in months 1 to 12. pre: [[month sold, orders, month shipped], ...]
// Stock is ordered at the end of a month and arrives at the start of the third month after: 30% down, 70% a month later, duty and freight on arrival.
function run(d,pre=[],o={}){const a={...A,...o},rows=[];let unit=landed(a.first),short=0,cash=a.start-BASE.setup-a.first*landed(a.first)-a.gifts*BASE.fee1,profit=-BASE.setup-a.gifts*(landed(a.first)+BASE.fee1),orders=0,sales=0;
 const pay={},arr={},sum=m=>pre.filter(p=>p[0]===m).reduce((s,p)=>s+p[1],0),ships=m=>pre.filter(p=>p[2]===m).reduce((s,p)=>s+p[1],0);
 const promo=a.commShare*a.comm, ad=a.adShare*a.adCost, full=mix(a.p1,a.p2), low=mix(a.pre1,a.pre2);
 const now=P=>P*(1-.029-promo)-.3-ad, later=P=>SHIP+P*(BASE.returns+BASE.guarantee);
 let stock=a.first-a.gifts;const come={};
 const buy=(m,sets)=>{const n=Math.max(300,Math.ceil(sets));come[m+3]=n;arr[m+3]=landed(n);cash-=.3*goods(n)*n;pay[m+1]=(pay[m+1]||0)+.7*goods(n)*n;pay[m+2]=(pay[m+2]||0)+duty(n)*n;return n};
 for(let m=0;m<=12;m++){const r=m?d[m-1]:0,q=sum(m),s=ships(m);
  if(come[m]){unit=(Math.max(0,stock)*unit+come[m]*arr[m])/(Math.max(0,stock)+come[m]);stock+=come[m]}stock-=(r+s)*PER;if(stock<-1)short++;
  cash+=r*(now(full)-later(full))+q*now(low)-q*low*a.hold+s*(low*a.hold-later(low))-(m?a.fixed(m):0)-(pay[m]||0);
  let n=0;const need=k=>((d[k-1]||0)+ships(k))*PER,gap=m<=9?need(m+1)+need(m+2)+need(m+3)-stock-(come[m+1]||0)-(come[m+2]||0):0; // order only what month m+3 will be missing
  if(gap>1)n=buy(m,gap);
  if(m)profit+=r*(now(full)-later(full)-PER*unit)+s*(now(low)-later(low)-PER*unit)-a.fixed(m);
  orders+=r+q;sales+=r*full+q*low;rows.push({m,regular:Math.round(r),pre:q,ordered:n,stock:Math.round(stock),cash:Math.round(cash),profit:Math.round(profit)})}
 return{rows,short,left:Math.round(stock),orders:Math.round(orders),sales:Math.round(sales),profit:Math.round(profit),low:Math.min(...rows.map(r=>r.cash)),lowMonth:rows.reduce((x,r)=>r.cash<x.cash?r:x).m,end:Math.round(cash)}}
const path=(g,b=[60,70,89])=>{const d=[...b];while(d.length<12)d.push(d.at(-1)*g);return d};
const PRE=[[0,90,1],[2,150,3]];
if(typeof module!=='undefined'){module.exports={A,run,path,PRE,landed,mix};if(require.main===module){
 const show=(t,x)=>{console.log('\n'+t,JSON.stringify({orders:x.orders,sales:x.sales,profit:x.profit,low:x.low,short:x.short,left:x.left,lowMonth:x.lowMonth,end:x.end}));console.table(x.rows)};
 show('Dream path, no pre-launch',run(path(1.46)));show('Dream path, two pre-launches',run(path(1.46),PRE));
 let g=3;while(run(path(g),PRE).low<2000&&g>1)g-=.01;console.log('fastest growth keeping $2,000 in hand',g.toFixed(2),run(path(g),PRE).profit);
 const flat=path(1,[60,60,60]),SP=[[0,40,1],[2,40,3]],half={commShare:0,adShare:.5,adCost:51,fixed:()=>80},free={commShare:0,adShare:0,fixed:()=>80};
 show('Steady, half ads, no pre-launch',run(flat,[],half));show('Steady, half ads, two pre-launches of 40',run(flat,SP,half));show('Steady, free videos, pre',run(flat,SP,free));show('Steady, free videos, none',run(flat,[],free));
 const net=(p,free)=>p*(1-.029-(free?0:A.commShare*A.comm))-.3-(free?0:A.adShare*A.adCost)-SHIP-p*(BASE.returns+BASE.guarantee),low=mix(A.pre1,A.pre2),ship2=300*landed(300);
 console.log('one pre-launch order leaves',net(low).toFixed(2),'before the set; next 300 sets cost',ship2.toFixed(0),'= orders',Math.ceil(ship2/net(low)),'or all free videos',Math.ceil(ship2/net(low,1)));
 show('Weak: 20 then stop pre-orders, slow sales',run(path(1,[25,25,25]),[[0,20,1]],half));
 for(const n of[20,40,90,150])console.log(n,'pre-launch orders collect',Math.round(n*mix(A.pre1,A.pre2)))}}

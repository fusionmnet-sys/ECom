// The premium numbers. Used by the plan page and by: node tools/premium-model.js
const BASE={factory:14,box:1.5,duty:.551,freight:1.5,inbound:.4,p1:89,p2:159,fee1:11.75*1.035,fee2:8.13*2*1.035,returns:.05,guarantee:.02,two:.3,ads:.5,adCost:51,orders:60,fixed:80,conv:.012,first:100,setup:800};
function model(o={}){const m={...BASE,...o};m.landed=(m.factory+m.box)*(1+m.duty)+m.freight+m.inbound;
 const left=(p,n,fee)=>p-m.landed*n-fee-(p*.029+.3)-p*(m.returns+m.guarantee);
 m.left1=left(m.p1,1,m.fee1);m.left2=left(m.p2,2,m.fee2);m.avg=m.left1*(1-m.two)+m.left2*m.two;m.sales=m.orders*(m.p1*(1-m.two)+m.p2*m.two);
 m.sets=m.orders*(1+m.two);m.adSpend=m.orders*m.ads*m.adCost;m.profit=m.orders*m.avg-m.adSpend-m.fixed;m.visits=m.orders/m.conv;
 m.stock=m.first*m.landed;m.cash=m.stock+m.setup+m.fixed*3;m.back=Math.ceil(m.cash/(m.left1+m.landed));return m}
if(typeof module!=='undefined'){module.exports={BASE,model};if(require.main===module){const f=x=>x.toFixed(2),b=model();
 console.log('landed',f(b.landed),'left1',f(b.left1),'left2',f(b.left2),'avg',f(b.avg),'stock',f(b.stock),'cash',f(b.cash),'sets to earn cash back',b.back);
 console.log('fees one',f(b.fee1),'card+returns+guarantee',f(b.p1*.099+.3),'two',f(b.landed*2),f(b.fee2),f(b.p2*.099+.3));
 for(const[p1,p2]of[[69,125],[79,139],[89,159],[99,179]])console.log(p1,p2,[10,14,18,22].map(x=>f(model({factory:x,p1,p2}).left1)).join(' '),'avg at 14:',f(model({p1,p2}).avg));
 for(const n of[20,60,150])console.log(n,[0,.5,1].map(a=>{const m=model({orders:n,ads:a});return f(m.profit)}).join(' '),'sales',f(model({orders:n}).sales),'visits',f(model({orders:n}).visits),'sets',f(model({orders:n}).sets))}}

// Three ways to pay for the first 300 sets, side by side. Run: node tools/risk-model.js
// Try your own numbers: node tools/risk-model.js 150 16   (150 sets at a $16 factory price)
// Unit costs come from premium-model.js and pre-launch prices from year-plan.js, so every page agrees.
// Everything in R is an estimate. Sources and warnings are in launch/RISKS.md.
const { BASE, model } = require('./premium-model.js');
const { A, mix } = require('./year-plan.js');

const R = {
  sets: BASE.first,
  prep: 500,        // samples $150 and trademark $350, paid before anyone buys. The rest of BASE.setup is the customs broker
  adTest: 150,      // $50 to the waitlist, then $100 on sales, the limits in launch/CONTENT.md
  deposit: 0.3,     // paid to the factory to start. The rest is paid after the inspection
  hold: A.hold,     // share of pre-order money the payment company keeps until sets ship
  quit: 0.33,       // pre-orders refunded if the date slips by two months
  ksQuit: 0.05,     // the same for Kickstarter backers
  ksCut: 0.08,      // Kickstarter 5% and card handling 3%, plus $0.30 a pledge
  ksOwn: 0.25,      // backers who find the campaign on Kickstarter itself, without you
  follow: 0.32,     // people who follow the page before launch and then pledge, Kickstarter's own average
  late: 0,          // days
  start: '2027-03-01', // the day after the go or no-go check
  // Days, following the month by month table in launch/ORDERING.md
  signed: 31,       // until the sample is signed and tested, so the first order can go in on April 1
  make: 60, check: 10, sail: 45, checkIn: 25, post: 4, // from factory order to a buyer's door
  preorder: 30,     // pre-orders stay open this long before you pay the factory
  list: 45, live: 30, paid: 24, // prepare a Kickstarter while the sample is finished, run it, receive the money
  plans: 90         // shop and Amazon plans start this long before sets can ship. With pre-orders, on the day those open
};
const WAYS = { own: '1. Own money', pre: '2. Pre-orders', ks: '3. Kickstarter' };
const CASES = [ // each takes the plan's numbers and returns what changes
  ['As planned', () => ({})],
  ['Factory price 25% higher', m => ({ factory: m.factory * 1.25 })],
  ['Ads cost twice as much', m => ({ adCost: m.adCost * 2 })],
  ['15% of sets come back', () => ({ returns: 0.15 })],
  ['Goods two months late', () => ({ late: 60 })],
  ['All four at once', m => ({ factory: m.factory * 1.25, adCost: m.adCost * 2, returns: 0.15, late: 60 })],
  ['US duty 7.5 points higher', m => ({ duty: m.duty + 0.075 })]
];

// One way of paying, worked through to the end. ads = share of buyers who come from paid ads.
// buyers = how many turn up. Leave it out to get exactly as many as are needed.
function plan(way, o = {}, ads = BASE.ads, buyers) {
  const m = { ...BASE, ...R, ...o }, per = 1 + BASE.two, broker = m.setup - m.prep;
  const stock = model(m).landed * m.sets, goods = (m.factory + m.box) * m.sets, onArrival = stock - goods; // onArrival = duty and freight
  const price = w => w === 'own' ? mix(m.p1, m.p2) : mix(A.pre1, A.pre2), P = price(way);
  const cardFee = w => price(w) * (w === 'ks' ? m.ksCut : 0.029) + 0.3, ad = ads * m.adCost;
  const after = w => mix(m.fee1, m.fee2) + price(w) * (m.returns + m.guarantee); // delivery and refunds, paid once sets ship
  const keep = w => price(w) - cardFee(w) - after(w) - ad; // what one average order leaves toward the stock

  // The calendar, in days after the start
  const ends = m.list + m.live, wait = { own: m.signed, pre: m.signed + m.preorder, ks: ends + m.paid }[way]; // before the factory is paid
  const packed = wait + m.make + m.check, landed = packed + m.sail + m.late, door = landed + m.checkIn + m.post;
  const opens = way === 'pre' ? m.signed : door - m.late - m.plans, months = Math.ceil((door - opens) / 30), fixed = m.fixed * months;

  // Own money: buyers until you have it all back. The other two: buyers who pay for the stock
  const target = way === 'own' ? m.prep + broker + stock + fixed + (ads ? 0 : m.adTest) : stock;
  const needed = keep(way) > 0 ? Math.ceil(target / keep(way)) : Infinity, n = buyers ?? needed, half = Math.floor(needed / 2);
  const adBill = k => Math.max(m.adTest, k * ad);
  const quit = m.late ? { own: 0, pre: m.quit, ks: m.ksQuit }[way] : 0;

  // Your own money in the business, day by day, when n buyers turn up. The lowest point is the worst moment
  const days = [], pay = (day, sum) => days.push([day, sum]);
  pay(-30, -m.prep);
  for (let k = 0; k < months; k++) pay(opens + k * 30, -m.fixed);
  pay({ own: door - m.post, pre: opens, ks: m.list }[way], -m.adTest);
  if (way === 'pre') pay(wait, n * (P * (1 - m.hold) - cardFee(way)) - adBill(n) + m.adTest);
  if (way === 'ks') { pay(ends, m.adTest - adBill(n)); pay(wait, n * (P - cardFee(way))); } // ads are paid before the pledges arrive
  pay(wait, -goods * m.deposit);
  pay(packed, -goods * (1 - m.deposit));
  if (quit) pay(landed - m.late - 1, -n * quit * P * (way === 'pre' ? 1 - m.hold : 1)); // refunds go out before the goods land
  pay(landed, -broker - onArrival);
  if (way !== 'own') pay(door - m.post, n * (1 - quit) * ((way === 'pre' ? P * m.hold : 0) - after(way))); // held money arrives as sets go out
  let cash = 0, worst = 0;
  for (const [, sum] of days.sort((a, b) => a[0] - b[0])) worst = Math.min(worst, cash += sum);

  const early = way === 'pre' ? m.fixed : 0; // a month of plans while pre-orders are open
  const orders = m.sets / per, first = way === 'own' ? 0 : Math.min(n * (1 - quit), orders); // the rest sell later, at the store price
  return {
    way, needed, setsNeeded: needed * per, goal: needed * P, stock, unit: stock / m.sets, keep: keep(way), worst: -worst,
    adLimit: keep(way) + ad - per * stock / m.sets, // above this, an order won by an ad loses money
    nobody: way === 'own' ? m.prep + broker + stock + fixed + m.adTest : m.prep + early + m.adTest,
    halfLoss: way === 'own' ? target - half * keep(way) : m.prep + early + adBill(half) + (way === 'pre' ? half * cardFee(way) : 0),
    ruined: m.prep + broker + fixed + (way === 'own' ? stock : adBill(n)) + (way === 'pre' ? stock + n * cardFee(way) : 0),
    claims: way === 'ks' ? n * P : 0,
    refunds: n * quit * P,
    left: first * keep(way) + (orders - first) * keep('own') - (way === 'own' ? 0 : n * quit * (cardFee(way) + ad)) - stock - m.prep - broker - fixed - (ads ? 0 : m.adTest),
    date: new Date(Date.parse(m.start) + door * 864e5)
  };
}
// People to sign up before a Kickstarter, if this share of them goes on to pledge
const signups = (backers, share) => Math.ceil(backers * (1 - R.ksOwn) / share);

module.exports = { R, WAYS, CASES, plan, signups };

if (require.main === module) {
  const [sets, factory] = process.argv.slice(2).map(Number), set = { sets: sets || R.sets, factory: factory || BASE.factory };
  const ways = Object.keys(WAYS), all = (o, ads) => ways.map(w => plan(w, { ...set, ...o }, ads));
  const usd = x => (x < 0 ? '-$' : '$') + Math.abs(Math.round(x)).toLocaleString('en-US'), num = x => x.toLocaleString('en-US');
  const day = d => d.toLocaleDateString('en-US', { month: 'short', day: 'numeric', year: 'numeric', timeZone: 'UTC' });
  const buyers = p => p.needed === Infinity ? 'never' : num(p.needed) + (p.setsNeeded > p.stock / p.unit ? ' *' : '');
  const table = (title, rows) => {
    const w = rows[0].map((_, i) => Math.max(...rows.map(r => String(r[i]).length)));
    console.log('\n' + title);
    rows.forEach((r, k) => {
      console.log('  ' + r.map((c, i) => i ? String(c).padStart(w[i]) : String(c).padEnd(w[i])).join('   ').trimEnd());
      if (!k) console.log('  ' + w.map(n => '-'.repeat(n)).join('   '));
    });
  };

  const now = plan('own', set);
  console.log(`${set.sets} sets at a $${set.factory} factory price: $${now.unit.toFixed(2)} a set landed, ${usd(now.stock)} in all.`);
  for (const [ads, name] of [[0, 'ALL BUYERS FROM FREE VIDEOS'], [BASE.ads, `HALF OF BUYERS FROM ADS, AT $${BASE.adCost} A SALE`]]) {
    const x = all({}, ads);
    table(name, [
      ['', ...Object.values(WAYS)],
      ['Most of your own money in, if it goes to plan', ...x.map(p => usd(p.worst))],
      ['  if the payment company keeps all pre-order money', ...all({ hold: 1 }, ads).map(p => usd(p.worst))],
      ['Lost if nobody buys', ...x.map(p => usd(p.nobody))],
      ['Lost if half the buyers you need turn up', ...x.map(p => usd(p.halfLoss))],
      ['Lost if the goods arrive ruined', ...x.map(p => usd(p.ruined))],
      ['  and backers could still claim up to', ...x.map(p => p.claims ? usd(p.claims) : '')],
      ['Buyers needed', ...x.map(buyers)],
      ['What they pay', ...x.map(p => usd(p.goal))],
      ...(ads ? [['Most an ad may cost per order', ...x.map(p => '$' + p.adLimit.toFixed(2))]] : []),
      ['First buyer has a set', ...x.map(p => day(p.date))],
      ['Left after every set is sold', ...x.map(p => usd(p.left))]
    ]);
  }
  console.log('\n  Buyers needed: way 1 counts buyers until all your money is back, ways 2 and 3 buyers who pay for the stock.');
  console.log('  Half the buyers: in way 1 you still hold the unsold sets. In way 2 you refund everyone, in way 3 nobody is charged.');
  console.log('  Ruined goods: in way 2 you refund everyone. In way 3 the pledges are spent or handed back, and backers may still take legal action.');

  for (const w of ways) {
    const base = plan(w, set).needed;
    table(`WHAT IF, WAY ${WAYS[w].toUpperCase()}`, [
      ['', 'Your money in', 'Lost if nobody buys', 'Buyers, free videos', 'Buyers, half ads', 'Left at the end', 'First set'],
      ...CASES.map(([name, change]) => {
        const o = { ...set, ...change({ ...BASE, ...set }) }, p = plan(w, o, BASE.ads, w === 'own' ? undefined : base);
        return [name, usd(p.worst), usd(p.nobody), buyers(plan(w, o, 0)), buyers(plan(w, o)), usd(p.left), day(p.date)];
      })
    ]);
  }
  console.log('\n  * more buyers than there are sets, so the first order cannot pay for itself.');
  console.log('  Money in and left at the end are for half ads, and the surprise comes after buyers have paid.');
  console.log(`  Two months late, way 2: about ${usd(plan('pre', { ...set, late: 60 }).refunds)} of refunds fall due before the goods land.`);

  table('SMALLER FIRST ORDERS, FREE VIDEOS, SAME FACTORY PRICE (small orders usually cost more a set)', [
    ['Sets', 'Way 1, your money in', 'Way 2, buyers', 'Way 3, backers', 'Goal', 'Kickstarter followers', 'or emails if 5% pledge', 'if 3%', 'if 1%'],
    ...[100, 150, 200, 300].map(n => {
      const [a, b, c] = all({ sets: n }, 0);
      return [n, usd(a.worst), buyers(b), buyers(c), usd(c.goal), ...[R.follow, 0.05, 0.03, 0.01].map(s => num(signups(c.needed, s)))];
    })
  ]);
  table('US DUTY ON BAGS FROM CHINA', [
    ['', 'Rate', 'One set landed', 'Whole order'],
    ...[['Now', 0], ['Proposed in November 2026', 0.075], ['Highest rate in the proposal', 0.275]].map(([name, up]) => {
      const p = plan('own', { ...set, duty: BASE.duty + up });
      return [name, ((BASE.duty + up) * 100).toFixed(1) + '%', '$' + p.unit.toFixed(2), usd(p.stock)];
    })
  ]);
}

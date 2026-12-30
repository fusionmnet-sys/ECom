{
  const shop = window.SHOP || { offers: [] };
  const pre = shop.prelaunch?.on ? shop.prelaunch : null, early = o => pre?.offers?.[o.id];
  const cost = o => early(o)?.price ?? o.price, link = o => (pre ? pre.shipBy && early(o)?.preorderUrl : o.checkoutUrl) || "", live = o => /^https:\/\//.test(link(o));
  document.querySelectorAll("[data-pre]").forEach(e => e.hidden = !pre);
  document.querySelectorAll("[data-sale]").forEach(e => e.hidden = !!pre);
  if (pre) {
    const say = { round: pre.round, sets: pre.sets, price: "$" + cost(shop.offers[0]), later: "$" + shop.offers[0].price, ship: pre.shipBy ? "Ships by " + pre.shipBy : "Ship date shown here before pre-orders open" };
    document.querySelectorAll("[data-say]").forEach(e => e.textContent = say[e.dataset.say]);
  }
  const data = document.getElementById("product-data");
  if (data) {
    const d = JSON.parse(data.textContent);
    d[0].offers = shop.offers.map(o => ({ "@type": "Offer", name: `${o.name} (${o.detail.split(",")[0]})`, price: cost(o).toFixed(2), priceCurrency: "USD", availability: "https://schema.org/" + (live(o) ? pre ? "PreOrder" : "InStock" : "OutOfStock") }));
    data.textContent = JSON.stringify(d);
  }
  const box = document.getElementById("offers"), buy = document.getElementById("checkout"), bar = document.querySelector(".bar");
  if (box && buy) {
    shop.offers.forEach((o, i) => {
      const l = document.createElement("label"), r = document.createElement("input"), t = document.createElement("span"), n = document.createElement("strong"), p = document.createElement("em");
      l.className = "offer"; r.type = "radio"; r.name = "offer"; r.value = o.id; r.id = "offer-" + o.id; r.checked = i === 0;
      n.textContent = o.name; t.append(n, o.detail);
      if (o.was) { const s = document.createElement("span"); s.className = "save"; s.textContent = pre ? `Save $${2 * cost(shop.offers[0]) - cost(o)} compared with two single sets` : `Save $${o.was - o.price} compared with two single sets`; t.append(s); }
      p.append("$" + cost(o)); l.append(r, t, p); box.append(l);
    });
    const draw = () => {
      const o = shop.offers.find(x => x.id === box.querySelector(":checked")?.value); if (!o) return;
      if (live(o)) { buy.href = link(o); buy.removeAttribute("aria-disabled"); buy.textContent = `${pre ? "Pre-order" : "Buy"} ${o.name.toLowerCase()}, $${cost(o)}`; }
      else { buy.removeAttribute("href"); buy.setAttribute("aria-disabled", "true"); buy.textContent = pre ? "Pre-orders open soon" : "Opening soon"; }
    };
    box.addEventListener("change", draw); draw();
    if (bar && window.IntersectionObserver) {
      const seen = new Map(), watch = new IntersectionObserver(es => { es.forEach(e => seen.set(e.target, e.isIntersecting)); bar.classList.toggle("on", ![...seen.values()].some(Boolean)); });
      watch.observe(document.querySelector(".hero")); watch.observe(document.getElementById("buy"));
    }
  }
  document.querySelectorAll("[data-mail]").forEach(e => {
    if (!shop.supportEmail) return;
    const a = document.createElement("a"); a.href = "mailto:" + shop.supportEmail; a.textContent = shop.supportEmail; e.append("Contact: ", a);
  });
}

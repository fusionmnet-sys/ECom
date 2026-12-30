{
  const shop = window.SHOP || { offers: [] };
  const live = o => /^https:\/\//.test(o.checkoutUrl || "");
  const box = document.getElementById("offers"), buy = document.getElementById("checkout"), bar = document.querySelector(".bar");
  if (box && buy) {
    shop.offers.forEach((o, i) => {
      const l = document.createElement("label"), r = document.createElement("input"), t = document.createElement("span"), n = document.createElement("strong"), p = document.createElement("em");
      l.className = "offer"; r.type = "radio"; r.name = "offer"; r.value = o.id; r.id = "offer-" + o.id; r.checked = i === 0;
      n.textContent = o.name; t.append(n, o.detail);
      if (o.was) { const s = document.createElement("span"); s.className = "save"; s.textContent = `Save $${o.was - o.price} compared with two single sets`; t.append(s); }
      p.append("$" + o.price); l.append(r, t, p); box.append(l);
    });
    const draw = () => {
      const o = shop.offers.find(x => x.id === box.querySelector(":checked")?.value); if (!o) return;
      if (live(o)) { buy.href = o.checkoutUrl; buy.removeAttribute("aria-disabled"); buy.textContent = `Buy ${o.name.toLowerCase()}, $${o.price}`; }
      else { buy.removeAttribute("href"); buy.setAttribute("aria-disabled", "true"); buy.textContent = "Opening soon"; }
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

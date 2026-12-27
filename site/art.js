// Product drawings. Replace with real photos once a sample arrives (see launch/PLAN.md).
{
  let uid = 0;
  const C = { blue: ["#2f55ea", "#17308f", "#6f8cf7"], red: ["#e8492b", "#a92a12", "#f58b74"], cream: ["#fbeed2", "#d8c08f", "#fffaf0"] };
  // A cube seen from above: fabric, mesh window, zipper with pull, handle.
  const top = (x, y, w, h, c, turn) => {
    const [a, b, l] = C[c], id = "m" + uid++, p = Math.min(w, h) * .13;
    return `<g transform="translate(${x} ${y})"><defs><pattern id="${id}" width="7" height="7" patternUnits="userSpaceOnUse" patternTransform="rotate(45)"><path d="M0 0H7M0 0V7" stroke="${a}" stroke-width="2.2"/></pattern></defs>
    <rect x="5" y="8" width="${w}" height="${h}" rx="18" fill="#0f1230" opacity=".28"/><rect width="${w}" height="${h}" rx="18" fill="${a}"/><path d="M18 ${h}H${w - 18}Q${w} ${h} ${w} ${h - 18}V${h * .55}Q${w * .7} ${h * .92} 0 ${h * .9}Q2 ${h} 18 ${h}Z" fill="${b}" opacity=".45"/>
    <rect x="5" y="5" width="${w - 10}" height="${h - 10}" rx="14" fill="none" stroke="${b}" stroke-width="4"/><rect x="5" y="5" width="${w - 10}" height="${h - 10}" rx="14" fill="none" stroke="${l}" stroke-width="1.6" stroke-dasharray="3 3"/>
    <rect x="${p + 6}" y="${p + 6}" width="${w - 2 * p - 12}" height="${h - 2 * p - 12}" rx="9" fill="${b}"/><path d="M${p + 14} ${h * .42}Q${w * .5} ${h * .3} ${w - p - 14} ${h * .44}M${p + 14} ${h * .64}Q${w * .5} ${h * .54} ${w - p - 14} ${h * .66}" stroke="${l}" stroke-width="5" opacity=".45" fill="none"/><rect x="${p + 6}" y="${p + 6}" width="${w - 2 * p - 12}" height="${h - 2 * p - 12}" rx="9" fill="url(#${id})"/>
    <rect x="${w * .5 - 24}" y="-7" width="48" height="13" rx="6" fill="${b}"/><g transform="translate(${w - 10} ${h * .3})"><rect x="-6" y="-7" width="12" height="13" rx="3" fill="#dfe4f2"/><rect x="-4" y="5" width="8" height="24" rx="4" fill="#ffc531" stroke="#15193a" stroke-width="1"/></g></g>`;
  };
  // The same cube from the side. k: 0 = full, 1 = second zipper closed.
  const side = k => {
    const h = 190 - 75 * k, y = 250 - h, [a, b, l] = C.red, bulge = 20 * (1 - k);
    return `<ellipse cx="270" cy="262" rx="232" ry="15" fill="#0f1d66" opacity=".55"/>
    <path d="M52 ${y + 24}Q56 ${y} 84 ${y}Q270 ${y - bulge} 456 ${y}Q484 ${y} 488 ${y + 24}V228Q484 252 458 252H82Q56 252 52 228Z" fill="${a}"/>
    <path d="M52 ${y + h * .6}Q270 ${y + h * .72} 488 ${y + h * .6}V228Q484 252 458 252H82Q56 252 52 228Z" fill="${b}" opacity=".5"/><path d="M84 ${y + 9}Q270 ${y + 9 - bulge} 456 ${y + 9}" stroke="${l}" stroke-width="5" fill="none" stroke-linecap="round" opacity=".8"/>
    ${[0, 1].map(i => { const zy = y + h * (i ? .62 : .36) + (i ? -h * .17 * k : 0); return `<path d="M52 ${zy}H488" stroke="#15193a" stroke-width="9"/><path d="M52 ${zy}H488" stroke="#dfe4f2" stroke-width="4" stroke-dasharray="4 3"/>${i ? `<g transform="translate(${90 + 360 * k} ${zy})"><rect x="-13" y="-9" width="26" height="18" rx="5" fill="#dfe4f2"/><rect x="-5" y="6" width="10" height="34" rx="5" fill="#ffc531" stroke="#15193a"/></g>` : `<rect x="440" y="${zy - 8}" width="22" height="16" rx="4" fill="#dfe4f2"/>`}`; }).join("")}
    <path d="M225 ${y + 3 - bulge / 2}q0 -22 45 -22t45 22" stroke="${b}" stroke-width="10" fill="none" stroke-linecap="round"/>`;
  };
  const packed = [[72, 84, 240, 196, "blue"], [328, 84, 240, 196, "red"], [72, 298, 182, 180, "cream"], [270, 298, 160, 180, "blue"], [446, 298, 122, 82, "cream"], [446, 396, 122, 82, "red"]];
  const suitcase = inside => `<svg viewBox="0 0 640 560" role="img" aria-label="Illustration of an open suitcase holding six packing cubes"><rect x="38" y="52" width="580" height="490" rx="46" fill="#b57c00" opacity=".45"/>
    <rect x="250" y="8" width="140" height="50" rx="20" fill="none" stroke="#15193a" stroke-width="15"/><rect x="26" y="36" width="588" height="490" rx="46" fill="#15193a"/><rect x="40" y="50" width="560" height="462" rx="36" fill="#2b3163"/><rect x="54" y="64" width="532" height="434" rx="26" fill="#f4f6ff"/><path d="M54 90Q54 64 80 64H560Q586 64 586 90V104Q320 82 54 108Z" fill="#c9d1ee"/>
    ${inside}
    <rect x="296" y="522" width="48" height="16" rx="6" fill="#ffc531" stroke="#15193a" stroke-width="3"/></svg>`;
  const steps = [
    `<path d="M50 150H250V70Q150 40 50 70Z" fill="#17308f"/>${["#ffc531", "#fff", "#e8492b", "#6f8cf7"].map((c, i) => `<rect x="${72 + i * 3}" y="${58 + i * 25}" width="${156 - i * 6}" height="21" rx="10" fill="${c}" stroke="#15193a" stroke-width="2"/>`).join("")}<path d="M50 128H250V160Q250 178 232 178H68Q50 178 50 160Z" fill="#2f55ea"/>`,
    `<rect x="50" y="72" width="200" height="106" rx="20" fill="#2f55ea"/><path d="M50 108H250" stroke="#15193a" stroke-width="9"/><path d="M50 108H250" stroke="#dfe4f2" stroke-width="4" stroke-dasharray="4 3"/><rect x="196" y="100" width="22" height="16" rx="4" fill="#dfe4f2"/><rect x="202" y="113" width="10" height="30" rx="5" fill="#ffc531" stroke="#15193a"/><path d="M86 90H168m-12-9l12 9l-12 9" stroke="#fff" stroke-width="6" fill="none" stroke-linecap="round" stroke-linejoin="round"/>`,
    `<rect x="50" y="116" width="200" height="62" rx="18" fill="#2f55ea"/><path d="M50 147H250" stroke="#15193a" stroke-width="9"/><path d="M50 147H250" stroke="#dfe4f2" stroke-width="4" stroke-dasharray="4 3"/><rect x="216" y="139" width="22" height="16" rx="4" fill="#dfe4f2"/><path d="M100 50V98m-12-13l12 13l12-13M200 50V98m-12-13l12 13l12-13" stroke="#e8492b" stroke-width="8" fill="none" stroke-linecap="round" stroke-linejoin="round"/>`];
  const put = (id, html) => { const e = document.getElementById(id); if (e) e.innerHTML = html; };
  put("suitcase", suitcase(packed.map(c => top(...c)).join("")));
  window.TuckArt = { top, side, suitcase, packed }; // used by tools/make-videos.js
  steps.forEach((s, i) => put("step" + i, `<svg viewBox="30 30 240 160" aria-hidden="true"><ellipse cx="150" cy="181" rx="112" ry="8" fill="#15193a" opacity=".18"/>${s}</svg>`));
  [["large", 240, 196, "blue"], ["medium", 190, 156, "red"], ["small", 140, 104, "cream"]].forEach(([n, w, h, c]) => put(n, `<svg viewBox="0 0 270 225" aria-hidden="true">${top((260 - w) / 2, 210 - h, w, h, c)}</svg>`));
  const range = document.getElementById("zip");
  if (range) { const draw = () => put("cube", `<svg viewBox="20 25 500 260" role="img" aria-label="Illustration of a packing cube getting flatter as the second zipper closes">${side(range.value / 100)}</svg>`); range.addEventListener("input", draw); draw(); }
}

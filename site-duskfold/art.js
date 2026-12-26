// Every picture on the page is drawn here. Silk colors come from the CSS variables --s1 (light) to --s4 (dark).
{
  let n = 0;
  const f = x => x.toFixed(1), q = (a, b, c, t) => (1 - t) * (1 - t) * a + 2 * (1 - t) * t * b + t * t * c;
  // The bonnet, centered on the forehead. v from 0 to 1 is how much hair is inside.
  const bonnet = (v = .6, o = {}) => {
    const id = "b" + n++, w = 178 + v * 128, h = 205 + v * 205, lean = 20 + v * 46;
    const crown = `M-150 34C${f(-w * 1.12)} ${f(-h * .1)} ${f(-w * 1.05)} ${f(-h * .98)} ${f(lean)} ${-f(h)}C${f(w * 1.2 + lean * .4)} ${f(-h)} ${f(w * 1.12)} ${f(-h * .08)} 150 34Q0 -100-150 34Z`;
    let folds = "", tucks = "";
    for (let i = 0; i <= 15; i++) {
      const t = i / 15, x = q(-150, 0, 150, t), y = q(34, -100, 34, t), a = Math.PI * (1 - t), r = .8 + .16 * Math.sin(i * 2.4);
      const X = Math.cos(a) * w * 1.02 * r + lean * .7, Y = -h * .36 - Math.sin(a) * h * .6 * r, bx = x + (x - 0) * .55 * (.6 + v), by = y - h * .34, d = 7 + (i * 7 % 5) * 2.6;
      folds += `<path d="M${f(x)} ${f(y)}Q${f(bx - d)} ${f(by)} ${f(X)} ${f(Y)}Q${f(bx + d * 1.6)} ${f(by + 6)} ${f(x + 5)} ${f(y)}Z" fill="var(${i % 2 ? "--s4" : "--s1"})" opacity="${i % 2 ? .62 : .8}"/>`;
    }
    for (let i = 1; i < 24; i++) { const t = i / 24, x = q(-152, 0, 152, t), y = q(36, -100, 36, t), k = (t - .5) * 9; tucks += `<path d="M${f(x)} ${f(y - 5)}q${f(k * .4 + 2)} 13 ${f(-k * .3)} ${i % 3 ? 20 : 29}" stroke="var(${i % 2 ? "--s4" : "--s1"})" stroke-width="${i % 3 ? 2.4 : 3.4}" opacity=".6"/>`; }
    return `<defs><radialGradient id="${id}g" cx=".36" cy=".3" r=".82"><stop offset="0" stop-color="var(--s1)"/><stop offset=".34" stop-color="var(--s2)"/><stop offset=".74" stop-color="var(--s3)"/><stop offset="1" stop-color="var(--s4)"/></radialGradient><filter id="${id}s" x="-20%" y="-20%" width="140%" height="140%"><feGaussianBlur stdDeviation="3.6"/></filter><filter id="${id}m" x="-40%" y="-40%" width="180%" height="180%"><feGaussianBlur stdDeviation="15"/></filter><clipPath id="${id}c"><path d="${crown}"/></clipPath></defs>
<path d="${crown}" fill="url(#${id}g)"/><g clip-path="url(#${id}c)"><g filter="url(#${id}s)">${folds}</g>
<g filter="url(#${id}m)"><path d="M${f(w * .5)} ${f(-h * .1)}Q${f(w * 1.1)} ${f(-h * .5)} ${f(w * .5)} ${f(-h)}L${f(w * 1.4)} ${f(-h)}V0Z" fill="var(--s4)" opacity=".5"/><path d="M${f(-w * .62)} ${f(-h * .4)}Q${f(-w * .5)} ${f(-h * .82)} ${f(-w * .02)} ${f(-h * .87)}Q${f(-w * .4)} ${f(-h * .64)} ${f(-w * .5)} ${f(-h * .36)}Z" fill="#fff" opacity=".62"/><path d="M-150 22Q0 -112 150 22" fill="none" stroke="var(--s4)" stroke-width="22" opacity=".55"/></g>${o.inside || ""}</g>
<path d="M-157 30Q0 -112 157 30L150 66Q0 -62-150 66Z" fill="var(--s2)"/><path d="M-153 51Q0 -86 153 51L150 66Q0 -62-150 66Z" fill="var(--s3)" opacity=".75"/><g fill="none" stroke-linecap="round">${tucks}</g><path d="M-150 32Q0 -108 150 32" fill="none" stroke="var(--s1)" stroke-width="2.5" opacity=".8"/>${o.bow === false ? "" : bow(140, 4, -22, .8)}`;
  };
  const bow = (x, y, r, s) => `<g transform="translate(${x} ${y}) rotate(${r}) scale(${s})"><path d="M-4 6C-20 44-52 72-44 128L-24 112L-10 130C-16 84 6 46 8 8Z" fill="var(--s3)"/><path d="M2 6C22 44 60 62 66 112L45 104L35 124C32 82 2 52-6 8Z" fill="var(--s2)"/><path d="M0 0C-30-44-92-52-98-22C-104 14-54 32 0 6Z" fill="var(--s2)"/><path d="M0 0C30-50 92-50 98-20C102 16 52 32 0 6Z" fill="var(--s2)"/><path d="M-6 2C-34-14-62-16-84-10C-62 14-32 16-6 5ZM6 2C34-14 62-16 84-8C62 16 32 16 6 5Z" fill="var(--s4)" opacity=".75"/><path d="M-16-15C-42-38-74-42-88-28M16-15C44-40 72-40 88-26" fill="none" stroke="var(--s1)" stroke-width="6" stroke-linecap="round" opacity=".85"/><rect x="-16" y="-15" width="32" height="33" rx="12" fill="var(--s2)"/><path d="M-6-10Q-10 4-5 13M5-11Q8 2 4 14" fill="none" stroke="var(--s4)" stroke-width="3" stroke-linecap="round" opacity=".7"/></g>`;
  const face = `<path d="M-62 150Q-54 236-112 262L120 262Q58 236 64 150Z" fill="#85482c"/><path d="M-62 176Q0 246 64 170L64 150H-62Z" fill="#5f2f1c" opacity=".55"/>
<path d="M-136 20C-142 96-118 150-74 186C-34 216 36 216 76 186C120 150 142 96 136 20Q0-130-136 20Z" fill="#a9613c"/><path d="M136 20C142 96 120 150 76 186C46 208 6 214-28 206C54 196 104 130 100-20Z" fill="#7d4027" opacity=".5"/>
<ellipse cx="-78" cy="112" rx="34" ry="22" fill="#d5714d" opacity=".42"/><ellipse cx="80" cy="112" rx="30" ry="20" fill="#c75f42" opacity=".36"/>
<g fill="none" stroke-linecap="round" stroke-linejoin="round"><g stroke="#2c130c"><path d="M-102 38Q-70 16-34 32M34 32Q70 16 102 38" stroke-width="8"/><path d="M-98 76Q-68 100-34 80M34 80Q68 100 98 76" stroke-width="6"/><path d="M-92 82l-10 9M-79 88l-6 11M-64 91l-2 12M-49 88l4 10M92 82l10 9M79 88l6 11M64 91l2 12M49 88l-4 10" stroke-width="4"/></g><path d="M-6 66Q-14 104-20 118Q-20 130-6 128Q0 134 6 128Q20 130 20 118" stroke="#6f3520" stroke-width="5"/><path d="M-6 74Q-8 94-6 110" stroke="#cf8659" stroke-width="7" opacity=".7"/></g>
<path d="M-36 160Q-14 146 0 153Q14 146 36 160Q0 168-36 160Z" fill="#8e2f2e"/><path d="M-36 160Q0 170 36 160Q18 184 0 184Q-18 184-36 160Z" fill="#b5473f"/><path d="M-14 172Q0 177 14 172" stroke="#e58a78" stroke-width="4" fill="none" stroke-linecap="round" opacity=".7"/>`;
  const svg = (w, h, label, body) => `<svg viewBox="0 0 ${w} ${h}" role="img" aria-label="${label}">${body}</svg>`;
  const put = (id, s) => { const e = document.getElementById(id); if (e) e.innerHTML = s; };

  put("sleeper", svg(900, 800, "Drawing of a person asleep on a pillow, wearing a full silk bonnet tied with a bow", `<defs><linearGradient id="pil" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#f4fbf6"/><stop offset=".6" stop-color="#cfe6da"/><stop offset="1" stop-color="#94bdab"/></linearGradient><linearGradient id="bl" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#2a8371"/><stop offset="1" stop-color="#145448"/></linearGradient><filter id="soft" x="-30%" y="-30%" width="160%" height="160%"><feGaussianBlur stdDeviation="22"/></filter></defs>
<path d="M70 190C40 120 90 96 160 110C360 74 620 70 800 96C880 84 910 120 880 196C905 340 904 470 884 600C905 690 860 716 780 690C590 716 330 716 150 696C70 716 36 676 66 596C44 450 46 330 70 190Z" fill="url(#pil)"/>
<path d="M100 150C180 170 220 210 250 260M850 150C800 190 770 220 752 262M96 650C150 610 190 590 230 580M850 640C810 610 780 590 740 580M120 330C170 340 200 360 214 384" fill="none" stroke="#8fb8a6" stroke-width="7" stroke-linecap="round" opacity=".6"/>
<ellipse cx="500" cy="380" rx="330" ry="290" fill="#0b3f37" opacity=".34" filter="url(#soft)"/>
<path d="M120 800C170 690 290 660 400 660C540 650 660 690 730 800Z" fill="#f0e4d4"/><g transform="translate(438 478) rotate(11)">${face}<path d="M-118 258Q-20 330 124 258L150 330H-150Z" fill="#f0e4d4"/><path d="M-112 260Q-60 300-6 330M118 260Q50 306-6 330" fill="none" stroke="#c9b79f" stroke-width="7" stroke-linecap="round"/>${bonnet(.92)}</g>
<path d="M-2600 800V752C-1900 700 -1300 790 -700 752C-420 734 -200 780 0 752C160 712 270 762 430 742C600 720 740 764 900 716V800Z" fill="url(#bl)"/><path d="M-2600 754C-1900 702 -1300 792 -700 754C-420 736 -200 782 0 754C160 714 270 764 430 744C600 722 740 766 900 718" fill="none" stroke="#7fc4b1" stroke-width="7"/>`));

  const alone = (label) => svg(700, 560, label, `<ellipse cx="350" cy="506" rx="230" ry="20" fill="#0b3f37" opacity=".16"/><g transform="translate(330 432)"><path d="M-150 60Q0 -66 150 60Q0 104-150 60Z" fill="var(--s4)"/><path d="M-138 60Q0 -44 138 60Q0 90-138 60Z" fill="var(--s3)" opacity=".8"/>${bonnet(.7)}</g>`);
  document.querySelectorAll("[data-bonnet]").forEach(e => e.innerHTML = alone(e.dataset.bonnet));

  put("tie", svg(420, 320, "Close-up of the silk bow that sets the fit", `<rect width="420" height="320" fill="#cfe6da"/><path d="M0 0H420V150Q210 70 0 170Z" fill="var(--s3)"/><g opacity=".7">${[20, 70, 120, 170, 260, 310, 360, 405].map((x, i) => `<path d="M${x} 0Q${x + 16} 70 ${x - 6} 150L${x + 14} 146Q${x + 34} 60 ${x + 22} 0Z" fill="var(${i % 2 ? "--s4" : "--s1"})"/>`).join("")}</g><path d="M0 128Q210 30 420 108V168Q210 90 0 190Z" fill="var(--s2)"/><path d="M0 132Q210 34 420 112" fill="none" stroke="var(--s1)" stroke-width="4"/>${bow(212, 124, -4, 1.5)}`));
  put("band", svg(420, 320, "Close-up of the wide flat band resting on the forehead", `<rect width="420" height="320" fill="#a9613c"/><path d="M0 250Q210 170 420 250V320H0Z" fill="#8d4d2f" opacity=".45"/><path d="M0 0H420V110Q210 30 0 110Z" fill="var(--s3)"/>${[-10, 40, 95, 150, 205, 260, 315, 370].map((x, i) => `<path d="M${x} 0Q${x + 26} 50 ${x + 14} 100L${x + 34} 96Q${x + 46} 40 ${x + 30} 0Z" fill="var(${i % 2 ? "--s4" : "--s1"})" opacity=".7"/>`).join("")}<path d="M0 98Q210 18 420 98V192Q210 112 0 192Z" fill="#6b3520" opacity=".35" transform="translate(0 10)"/><path d="M0 92Q210 12 420 92V186Q210 106 0 186Z" fill="var(--s2)"/><path d="M0 128Q210 48 420 128V160Q210 80 0 160Z" fill="var(--s1)" opacity=".6"/><path d="M0 100Q210 20 420 100M0 178Q210 98 420 178" fill="none" stroke="var(--s4)" stroke-width="3" stroke-dasharray="11 8" opacity=".8"/>`));
  put("layers", svg(420, 320, "Close-up of the hem turned back, showing silk on the inside too", `<rect width="420" height="320" fill="#0f4d43"/><path d="M0 0H420V190C330 230 250 250 170 320H0Z" fill="var(--s2)"/>${[30, 110, 200, 290, 370].map((x, i) => `<path d="M${x} 0C${x + 40} 90 ${x - 40} 180 ${x - 60} 320H${x - 30}C${x} 200 ${x + 80} 100 ${x + 34} 0Z" fill="var(${i % 2 ? "--s1" : "--s4"})" opacity=".55"/>`).join("")}<path d="M420 190C330 230 250 250 170 320C190 210 180 130 250 96C320 70 380 120 420 190Z" fill="#fff" opacity=".97"/><path d="M420 190C330 230 250 250 170 320C190 210 180 130 250 96C320 70 380 120 420 190Z" fill="var(--s1)" opacity=".75"/><path d="M392 172C330 150 262 180 214 270M352 122C290 116 226 160 200 230" fill="none" stroke="var(--s3)" stroke-width="9" stroke-linecap="round" opacity=".5"/><path d="M184 296C204 214 200 146 256 112C312 90 362 128 398 182" fill="none" stroke="var(--s4)" stroke-width="3" stroke-dasharray="11 8"/>`));

  // The room demo: slide from short hair to long braids.
  const hair = v => {
    const w = 118 + v * 128, h = 116 + v * 208; let s = "", k = 0;
    for (let y = 0; y < 9; y++) for (let x = 0; x < 11; x++) {
      const a = (x / 10 - .5) * 2, b = y / 8, X = a * w * Math.sqrt(1 - Math.pow(b * .86, 2)) + (20 + v * 46) * b, Y = 6 - 70 * (1 - a * a) * (1 - b * .4) - b * h * .82, r = 12 + v * 8 + (k++ * 5 % 4);
      s += `<path d="M${f(X - r)} ${f(Y)}a${f(r)} ${f(r)} 0 1 1 ${f(r)} ${f(r)}a${f(r * .6)} ${f(r * .6)} 0 1 1 ${f(r * .4)} ${f(-r)}"/>`;
    }
    return `<g fill="none" stroke="#1d0d08" stroke-width="${f(7 + v * 4)}" stroke-linecap="round" opacity=".5">${s}</g>`;
  };
  const range = document.getElementById("hair");
  if (range) {
    const names = ["A short crop", "A blowout or a bob", "Curls or a twist-out", "Long braids or locs"];
    const draw = () => {
      const v = range.value / 100, name = names[Math.min(3, Math.floor(v * 4))]; n = 900;
      put("room", svg(760, 760, "Drawing of the bonnet with hair showing through it. It grows as you slide.", `<g transform="translate(360 480)">${face}<path d="M-100 236Q0 320 108 236C190 250 260 262 290 300H-290C-262 262-180 250-100 236Z" fill="#f0e4d4"/>${bonnet(v, { inside: hair(v) })}</g>`).replace("0 0 760 760", "0 55 760 705"));
      document.getElementById("style").textContent = name; range.setAttribute("aria-valuetext", name);
    };
    range.addEventListener("input", draw); draw();
  }
  document.querySelectorAll("[name=silk]").forEach(r => r.addEventListener("change", () => { document.documentElement.dataset.silk = r.value; }));
}

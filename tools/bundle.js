// Packs the shop into one file for places that take a single page. Usage: node tools/bundle.js OUT.html
const fs=require('fs'),p=require('path'),S=f=>fs.readFileSync(p.join(__dirname,'../site',f),'utf8');
const legal=S('policies.html').match(/<main class="legal">([\s\S]*?)<\/main>/)[1].replace(/<h1[\s\S]*?<\/h1>/,'<h2>Shipping, returns, privacy and terms</h2>').replace(/<h2 id/g,'<h3 id').replace(/(<h3 id[^>]*>[^<]*)<\/h2>/g,'$1</h3>');
let h=S('index.html').replace(/<link href="https:\/\/fonts[^>]*>/,'').replace('<link rel="stylesheet" href="style.css">',()=>`<style>${S('style.css').replace(/Outfit,/g,'Outfit,"Avenir Next",')}</style>`)
 .replace(/<script src="(\w+\.js)"><\/script>/g,(m,f)=>`<script>${S(f)}</script>`).replace('</main>',()=>`<section class="legal" id="policies">${legal}</section></main>`).replace(/href="policies\.html(?:#\w+)?"/g,'href="#policies"').replace(/ This page loads its typeface from Google Fonts, which receives your IP address\./,'')
 .replace('</body>',`<script>document.addEventListener("click",e=>{const a=e.target.closest('a[href^="#"]');if(a){e.preventDefault();document.querySelector(a.getAttribute("href"))?.scrollIntoView({behavior:"smooth"})}})</script></body>`);
fs.writeFileSync(process.argv[2],h);

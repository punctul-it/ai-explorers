// Transformă toate SVG-urile din art/ui/kit în PNG-uri transparente, la rezoluție dublă
// (în art/ui/kit/png/). În Roblox, imaginile se folosesc cu SliceScale = 0.5, ca să apară
// la mărimea desenului, dar clare pe ecranele fine de telefon; SliceCenter se dă în
// pixelii imaginii (adică dublul valorilor din comentariile SVG-urilor).
//
// Folosire (o singură dată: npm install @resvg/resvg-js):
//   node art/ui/kit/exporta-png.js

const fs = require("fs");
const path = require("path");
const { Resvg } = require("@resvg/resvg-js");

const SCARA = 2;
const dosar = __dirname;
const iesire = path.join(dosar, "png");
fs.mkdirSync(iesire, { recursive: true });

for (const fisier of fs.readdirSync(dosar).filter((f) => f.endsWith(".svg"))) {
  const svg = fs.readFileSync(path.join(dosar, fisier), "utf8");
  const png = new Resvg(svg, { fitTo: { mode: "zoom", value: SCARA }, background: "rgba(0,0,0,0)" }).render().asPng();
  const nume = fisier.replace(/\.svg$/, ".png");
  fs.writeFileSync(path.join(iesire, nume), png);
  console.log("exportat:", nume);
}

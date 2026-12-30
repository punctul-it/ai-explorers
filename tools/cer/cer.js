// Generatorul cerului Stației Neuron (Lighting.CerNebuloasa): 6 imagini pentru Sky, calculate
// din direcția 3D a fiecărui pixel, deci se îmbină perfect la margini (nebuloasa e zgomot 3D).
// Conține: fond albastru-noapte, stele (unele mari, cu halou), o nebuloasă cyan–mov în bandă
// (culorile jocului) și o planetă cu inel de atmosferă, plus o lună mică. Fără text și fără
// linkuri pe imagini (moderarea Roblox respinge imaginile cu adrese).
// Rulare:  node tools/cer/cer.js [test|final] [mărime]  → tools/cer/out/<Fata>.png
//   test: fiecare față colorată după direcție (ca să verificăm orientarea fețelor în Roblox)
// Orientarea fețelor e cea din Roblox, verificată în Studio cu modul „test” (27 noiembrie
// 2026): fețele laterale sunt oglindite față de cubemap-urile OpenGL (Lf e spre +X, Rt spre −X),
// iar Up și Dn sunt rotite cu 90°.

const fs = require('fs');
const path = require('path');
const zlib = require('zlib');

const mod = process.argv[2] || 'final';
const N = parseInt(process.argv[3] || (mod === 'test' ? '64' : '1024'), 10);
const OUT = path.join(__dirname, 'out');
fs.mkdirSync(OUT, { recursive: true });

// ---------- PNG ----------
const CRC = (() => {
  const t = new Uint32Array(256);
  for (let n = 0; n < 256; n++) { let c = n; for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1; t[n] = c >>> 0; }
  return t;
})();
function crc32(buf) { let c = 0xffffffff; for (const b of buf) c = CRC[(c ^ b) & 0xff] ^ (c >>> 8); return (c ^ 0xffffffff) >>> 0; }
function chunk(tip, date) {
  const len = Buffer.alloc(4); len.writeUInt32BE(date.length);
  const td = Buffer.concat([Buffer.from(tip), date]);
  const crc = Buffer.alloc(4); crc.writeUInt32BE(crc32(td));
  return Buffer.concat([len, td, crc]);
}
function scriePng(fisier, w, h, rgb) {
  const brut = Buffer.alloc((w * 3 + 1) * h);
  for (let y = 0; y < h; y++) { brut[y * (w * 3 + 1)] = 0; rgb.copy(brut, y * (w * 3 + 1) + 1, y * w * 3, (y + 1) * w * 3); }
  const ihdr = Buffer.alloc(13); ihdr.writeUInt32BE(w, 0); ihdr.writeUInt32BE(h, 4); ihdr[8] = 8; ihdr[9] = 2;
  fs.writeFileSync(fisier, Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), chunk('IHDR', ihdr),
    chunk('IDAT', zlib.deflateSync(brut, { level: 9 })), chunk('IEND', Buffer.alloc(0))]));
}

// ---------- matematică ----------
const norm = (v) => { const l = Math.hypot(v[0], v[1], v[2]); return [v[0] / l, v[1] / l, v[2] / l]; };
const dot = (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2];
const mix = (a, b, t) => [a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t];
const clamp = (x, a, b) => Math.max(a, Math.min(b, x));
const smooth = (a, b, x) => { const t = clamp((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t); };
const hex = (h) => [parseInt(h.slice(0, 2), 16) / 255, parseInt(h.slice(2, 4), 16) / 255, parseInt(h.slice(4, 6), 16) / 255];

// zgomot 3D (value noise neted) și fbm
function hash3(x, y, z) {
  let h = (x * 374761393 + y * 668265263 + z * 1274126177) | 0;
  h = Math.imul(h ^ (h >>> 13), 1274126177);
  return ((h ^ (h >>> 16)) >>> 0) / 4294967295;
}
function noise(x, y, z) {
  const xi = Math.floor(x), yi = Math.floor(y), zi = Math.floor(z);
  const xf = x - xi, yf = y - yi, zf = z - zi;
  const u = xf * xf * (3 - 2 * xf), v = yf * yf * (3 - 2 * yf), w = zf * zf * (3 - 2 * zf);
  const l = (a, b, t) => a + (b - a) * t;
  const c = (dx, dy, dz) => hash3(xi + dx, yi + dy, zi + dz);
  return l(l(l(c(0, 0, 0), c(1, 0, 0), u), l(c(0, 1, 0), c(1, 1, 0), u), v),
    l(l(c(0, 0, 1), c(1, 0, 1), u), l(c(0, 1, 1), c(1, 1, 1), u), v), w);
}
function fbm(p, oct) {
  let s = 0, a = 0.5, f = 1;
  for (let i = 0; i < oct; i++) { s += a * noise(p[0] * f + 17.3 * i, p[1] * f - 9.1 * i, p[2] * f + 3.7 * i); f *= 2.03; a *= 0.5; }
  return s;
}

// ---------- fețele ----------
// (u, v) în [-1, 1], u spre dreapta, v în jos pe imagine
const FETE = {
  Lf: (u, v) => [1, -v, u],
  Rt: (u, v) => [-1, -v, -u],
  Ft: (u, v) => [u, -v, -1],
  Bk: (u, v) => [-u, -v, 1],
  Up: (u, v) => [-v, 1, -u],
  Dn: (u, v) => [v, -1, -u],
};

// ---------- scena ----------
const FOND_SUS = hex('0b1530'), FOND_JOS = hex('04060f');
const CYAN = hex('2fb8e6'), MOV = hex('8a3fd1'), ROZ = hex('d24a9c');
const BANDA = norm([0.35, 0.8, -0.48]); // normala planului nebuloasei
const SOARE = norm([0.6, 0.45, 0.65]); // de unde vine lumina pe planetă
// planeta: în spatele stației, jos (camera intro-ului privește spre -Z și în jos)
const PLANETA = norm([-0.55, -0.42, -0.72]);
const RAZA_P = 0.30; // raza unghiulară (radiani), ~17°
const LUNA = norm([0.62, 0.32, -0.71]);
const RAZA_L = 0.045;

// stele mari, la direcții întâmplătoare (fixe)
const steleMari = [];
{
  let s = 12345;
  const r = () => { s = (Math.imul(s, 1103515245) + 12345) >>> 0; return s / 4294967296; };
  for (let i = 0; i < 260; i++) {
    const z = r() * 2 - 1, t = r() * Math.PI * 2, q = Math.sqrt(1 - z * z);
    steleMari.push({ d: [q * Math.cos(t), z, q * Math.sin(t)], m: 0.3 + r() * r() * 1.4, c: r() });
  }
}

// stelele mari, puse într-o grilă de direcții, ca fiecare pixel să verifice doar câteva
const CEL = 0.08, RAZA_STEA = 0.05;
const grila = new Map();
for (const st of steleMari) {
  const lo = st.d.map((x) => Math.floor((x - RAZA_STEA) / CEL)), hi = st.d.map((x) => Math.floor((x + RAZA_STEA) / CEL));
  for (let i = lo[0]; i <= hi[0]; i++) for (let j = lo[1]; j <= hi[1]; j++) for (let k = lo[2]; k <= hi[2]; k++) {
    const cheie = i + ',' + j + ',' + k;
    if (!grila.has(cheie)) grila.set(cheie, []);
    grila.get(cheie).push(st);
  }
}

function culoare(d, px) {
  if (mod === 'test') return [(d[0] + 1) / 2, (d[1] + 1) / 2, (d[2] + 1) / 2];
  // fond
  let c = mix(FOND_JOS, FOND_SUS, smooth(-0.6, 0.8, d[1]));
  // nebuloasa, într-o bandă largă
  const inBanda = Math.exp(-Math.pow(dot(d, BANDA) / 0.42, 2));
  const p = [d[0] * 2.4, d[1] * 2.4, d[2] * 2.4];
  const n1 = fbm(p, 6), n2 = fbm([p[0] + 5.2, p[1] - 1.3, p[2] + 2.7], 5);
  const nor = smooth(0.36, 0.74, n1) * inBanda;
  const nuanta = smooth(0.3, 0.7, n2);
  const neb = mix(mix(CYAN, MOV, nuanta), ROZ, smooth(0.62, 0.85, n2) * 0.6);
  c = mix(c, neb, nor * 0.9);
  // fire mai luminoase în nebuloasă
  const fir = smooth(0.66, 0.82, fbm([p[0] * 2.1, p[1] * 2.1, p[2] * 2.1], 4)) * inBanda * nor;
  c = mix(c, [0.85, 0.95, 1], fir * 0.35);
  // stele mici: zgomot la frecvență mare, prag
  const st = hash3(Math.floor(d[0] * px), Math.floor(d[1] * px), Math.floor(d[2] * px));
  if (st > 0.9965) { const b = (st - 0.9965) / 0.0035; c = mix(c, [1, 1, 1], 0.35 + b * 0.65); }
  // stele mari cu halou
  for (const s of grila.get(Math.floor(d[0] / CEL) + ',' + Math.floor(d[1] / CEL) + ',' + Math.floor(d[2] / CEL)) || []) {
    const a = 1 - dot(d, s.d);
    if (a < 0.0004 * s.m) {
      const ung = Math.sqrt(2 * a);
      const nucleu = Math.exp(-Math.pow(ung / (0.0016 * s.m), 2));
      const halou = Math.exp(-ung / (0.006 * s.m)) * 0.35;
      const tenta = s.c < 0.3 ? hex('9fd8ff') : s.c > 0.8 ? hex('ffd9a8') : [1, 1, 1];
      c = mix(c, tenta, clamp(nucleu + halou, 0, 1));
    }
  }
  // planeta
  const cosP = dot(d, PLANETA);
  const ungP = Math.acos(clamp(cosP, -1, 1));
  if (ungP < RAZA_P * 1.25) {
    // atmosfera (halou) în jurul ei
    const rim = Math.exp(-Math.max(0, ungP - RAZA_P) / 0.025);
    if (ungP > RAZA_P) c = mix(c, hex('5fd0ff'), rim * 0.55);
    else {
      // punctul de pe sferă: normala aproximată din poziția pe disc
      const r = ungP / RAZA_P; // 0 centru, 1 margine
      const z = Math.sqrt(1 - r * r);
      // axe pe disc
      const ax = norm([PLANETA[2], 0, -PLANETA[0]]);
      const ay = [PLANETA[1] * ax[2] - PLANETA[2] * ax[1], PLANETA[2] * ax[0] - PLANETA[0] * ax[2], PLANETA[0] * ax[1] - PLANETA[1] * ax[0]];
      const proiect = [d[0] - PLANETA[0] * cosP, d[1] - PLANETA[1] * cosP, d[2] - PLANETA[2] * cosP];
      const l = Math.hypot(...proiect) || 1;
      const ex = dot(proiect, ax) / l * r, ey = dot(proiect, ay) / l * r;
      // normala sferei văzută de noi (spre noi = -PLANETA)
      const nrm = norm([ax[0] * ex + ay[0] * ey - PLANETA[0] * z, ax[1] * ex + ay[1] * ey - PLANETA[1] * z, ax[2] * ex + ay[2] * ey - PLANETA[2] * z]);
      const lum = clamp(dot(nrm, SOARE) * 0.9 + 0.12, 0.03, 1);
      // benzi de gaz + vârtejuri
      const lat = ey;
      const benzi = fbm([lat * 7, ex * 1.2, 3.3], 4);
      const baza = mix(hex('1d4f8a'), hex('3fa7c9'), smooth(0.35, 0.7, benzi));
      const nori = smooth(0.55, 0.8, fbm([ex * 5, ey * 9, 1.7], 5));
      let pl = mix(baza, hex('cfefff'), nori * 0.45);
      pl = [pl[0] * lum, pl[1] * lum, pl[2] * lum];
      // marginea luminată de atmosferă
      pl = mix(pl, hex('7fe0ff'), Math.pow(r, 6) * 0.6 * clamp(lum * 1.5, 0.2, 1));
      c = pl;
    }
  }
  // luna
  const ungL = Math.acos(clamp(dot(d, LUNA), -1, 1));
  if (ungL < RAZA_L) {
    const r = ungL / RAZA_L;
    const cr = smooth(0.5, 0.75, fbm([d[0] * 60, d[1] * 60, d[2] * 60], 3));
    const lumL = clamp(1 - r * 0.6, 0.2, 1);
    c = mix(hex('c9cfdb'), hex('8c93a3'), cr).map((x) => x * lumL);
  } else if (ungL < RAZA_L * 1.6) {
    c = mix(c, hex('aab4c8'), Math.exp(-(ungL - RAZA_L) / 0.006) * 0.3);
  }
  return c;
}

for (const [nume, f] of Object.entries(FETE)) {
  const rgb = Buffer.alloc(N * N * 3);
  for (let y = 0; y < N; y++) {
    for (let x = 0; x < N; x++) {
      const u = ((x + 0.5) / N) * 2 - 1, v = ((y + 0.5) / N) * 2 - 1;
      const d = norm(f(u, v));
      const c = culoare(d, 900);
      const i = (y * N + x) * 3;
      // puțin „grain” ca să nu apară trepte de culoare
      const g = (hash3(x, y, nume.charCodeAt(0)) - 0.5) / 255;
      rgb[i] = clamp(Math.round((c[0] + g) * 255), 0, 255);
      rgb[i + 1] = clamp(Math.round((c[1] + g) * 255), 0, 255);
      rgb[i + 2] = clamp(Math.round((c[2] + g) * 255), 0, 255);
    }
  }
  scriePng(path.join(OUT, `${mod}_${nume}.png`), N, N, rgb);
  console.log('scris', nume);
}

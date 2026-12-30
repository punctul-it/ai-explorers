# Kitul de UI Punctul IT

Piesele interfeței (cadre, butoane, file, bare) sunt desenate de mână ca SVG, în stilul Punctul IT: bleumarin închis, margini cyan luminoase și colțuri tăiate ca parantezele din logo. Sunt ale asociației, fără licențe de la terți.

- `*.svg`: sursele. Fiecare fișier are un comentariu cu ce este și ce `SliceCenter` folosește.
- `exporta-png.js`: face PNG-urile, la rezoluție dublă, în `png/`. Rulezi o singură dată `npm install @resvg/resvg-js`, apoi `node art/ui/kit/exporta-png.js`.
- `previzualizare.html`: toate piesele pe fundal de joc, întinse ca în Roblox, plus machete. Se deschide printr-un server local, pentru că imaginile sunt relative (de exemplu `npx serve art/ui`).
- `previzualizare-v2.html`: piesele din a doua rundă (cip, loc gol, tavă, gem), colorate ca în Roblox.

Fonturile alese: **Michroma** pentru titluri și butoane (cu majuscule), **Titillium Web** pentru text, **Sarpanch** pentru cifre. Toate există în Roblox (`Font.new("rbxasset://fonts/families/<Nume>.json")`).

## În Roblox

Fiecare piesă e un `ImageLabel` sau `ImageButton` cu `ScaleType = Slice` și `SliceScale = 0.5`, pentru că PNG-urile sunt la rezoluție dublă. `SliceCenter` e dat în pixelii PNG-ului.

| Piesă | Id Roblox | SliceCenter |
|---|---|---|
| panou (cu umbră) | rbxassetid://76247729076723 | Rect(144, 144, 368, 368) |
| panou, fără umbră (cardul din statistici) | rbxassetid://102431901166394 | Rect(144, 144, 368, 368) |
| buton-principal | rbxassetid://99144249525116 | Rect(68, 56, 412, 124) |
| buton-secundar | rbxassetid://116802613998225 | Rect(68, 56, 412, 124) |
| fila | rbxassetid://101555904547315 | Rect(44, 40, 196, 72) |
| fila-aleasa | rbxassetid://129934347181443 | Rect(44, 40, 196, 72) |
| bara-fundal | rbxassetid://108298964400644 | Rect(24, 20, 216, 28) |
| bara-umplere | rbxassetid://128036463917310 | Rect(24, 20, 216, 28) |
| cip (se colorează cu ImageColor3) | rbxassetid://112189167192845 | Rect(32, 32, 208, 100) |
| cip-contur | rbxassetid://137331492559630 | Rect(32, 32, 208, 100) |
| loc-gol | rbxassetid://85762576459286 | Rect(32, 32, 208, 100) |
| tava | rbxassetid://98128468253095 | Rect(48, 48, 208, 80) |
| gem (întreg, se colorează) | rbxassetid://92292540078216 | - |
| gem-ales | rbxassetid://100399122063514 | - |
| comanda-inainte / stanga / dreapta / sari / ia | 85219318875516 / 139759351300961 / 101802239506474 / 137958570960694 / 88669531019404 | - |

Umbrele sunt desenate în imagini, sub piesă: panoul are jos o margine mai mare (40px în SVG), iar butoanele și cipurile au fața sus și grosimea plus umbra jos. De aceea, textul unui buton stă pe față, nu pe toată înălțimea: la `SliceScale` s, `Eticheta` are `Position = (0, 36s, 0, 20s)` și `Size = (1, -72s, 1, -72s)`.

Textul unui buton sau al unei file stă într-un `TextLabel` copil numit `Eticheta`, nu `Text`: în teste, `imagine.Text` (un copil numit „Text” al unui `ImageLabel`) a dat eroare în loc să găsească copilul.

Cipurile (pașii și blocurile din editor) sunt desenate alb-gri și primesc culoarea prin `ImageColor3`: bleumarin pentru comenzi, culoarea exemplului la Turn. Tot așa gemurile din Atelier. Conturul cyan e o imagine separată pusă peste, ca să nu se coloreze.

Folosite în toată interfața din `StarterGui`: `Oferta` („Vrei să începi?”), `Statistici`, `Rezultat` (ecranul de final), `Lectie` (banda de sarcină și butoanele de jos), `Program` (editorul de comenzi, exemple și filtre: o bară jos, ca o bară de joc), `Sac` (bara sacului) și `Atelier`. Unde un cadru trebuie să fie mai mic (banda de sarcină, bara editorului, bara sacului, Atelierul), `SliceScale` e sub 0.5, ca parantezele din colțuri să iasă mai mici. Butoanele din `Meniu` sunt rotunde, cu iconițe randate în Blender (vezi `art/ui/README.md`).

Pe PC, interfața se mărește singură după mărimea ecranului (`UI/Scalare.lua`); pe telefon rămâne la scara 1. `schite.html` are schițele de pe care s-a pornit, pentru telefon și PC.

Textele cu majuscule și diacritice (ÎNCEPE!, FAȚĂ) se scriu direct așa: `string.upper` din Lua nu transformă literele cu diacritice.

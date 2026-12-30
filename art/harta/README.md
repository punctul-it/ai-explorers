# Harta

Harta de acum (în joc) e o placă de circuit, făcută din `KitHarta`. Harta nouă, în lucru, e **Stația Neuron**: o stație spațială în formă de neuron. Conceptul e în `statia-neuron.html`; celelalte variante discutate sunt în `schite-harta.html`.

## Stația Neuron: kitul modular (`StatiaKit.blend`)

Interiorul stației se construiește în Studio din piese care se lipesc pe o grilă de **16 studs**. În Blender, **1 unitate = 1 stud**.

| Piesă | Ce e | Unde îi e originea |
|---|---|---|
| `Podea` | placă 16×16 cu patru panouri | colțul de jos; fața de sus la înălțimea 0 |
| `PodeaLumina` | placă cu o linie de lumină pe mijloc (holuri, arată drumul) | la fel |
| `Perete` | perete 16 lat, 16 înalt: jos drept, sus înclinat spre interior | colțul de jos al spatelui; fața spre +Y |
| `PereteGeam` | același perete, cu un geam mare spre spațiu | la fel |
| `PereteUsa` | perete cu gol de ușă (8 lat, 9 înalt) și lumina de stare deasupra | la fel |
| `Usa` | ușa în două foi, separat, ca să poată glisa din script | pe același loc ca `PereteUsa` |
| `PereteTunel` | sasul: perete cu gol în forma tunelului (13.4 lat), cu ramă și dungă de lumină; pe aici intră tunelurile în camere | la fel ca pereții |
| `Banda` | bandă rulantă de 4 × 16, cu balustradă de sticlă spre mijlocul tunelului | colțul; merge pe Y |
| `Colt` | stâlp octogonal pentru colțurile camerelor | centrul stâlpului |
| `Tavan` | placă de tavan cu panou de lumină | colțul; se pune la înălțimea 16 |
| `Tunel` | bucată de 16 din tunelul de sticlă dintre module (axonii neuronului) | colțul; tunelul merge pe Y |
| `Hublou` | fereastră rotundă, de pus pe perete sau în tavan | colțul de jos al ramei |

Fiecare piesă e un Empty `K_<Nume>` cu câte un obiect pe material, pentru că în Roblox un MeshPart are o singură culoare și un singur material:

| Material | Culoare | În Roblox |
|---|---|---|
| `St_Alb` | #E8EEF5 | SmoothPlastic |
| `St_Gri` | #8E9AAD | Metal |
| `St_Bleumarin` | #1E2A44 | SmoothPlastic |
| `St_Cyan` | #50DCFF | Neon |
| `St_Sticla` | #9FD8FF | Glass, transparent |
| `St_Accent` | alb | Neon, colorat în Roblox cu culoarea zonei (sau roșu cât e ușa încuiată) |

Uneltele de modelat (cutii teșite, prisme, unirea pe material) sunt în textul `kit_unelte` din fișier. O piesă nouă se face cu aceleași funcții, ca să arate la fel. Colecția `Demo` are o cameră asamblată din piese, cu un tunel, o planetă și lumini; din ea sunt randările din `previzualizari/`. Fiecare piesă are sub 500 de triunghiuri.

**Export:** `export/<Nume>.fbx`, câte un fișier pe piesă, cu originea în (0, 0, 0). La import în Studio se folosesc aceleași setări ca la kitul vechi (mai jos).

**Urmează:**
1. Nucleul: sala cu dom de sticlă, nucleul de energie, holograma stației.
2. Modulele hexagonale ale zonelor, cu pereți la 120°.
3. Exteriorul: inelul, panouri solare, antene.
4. Recuzita pe module, apoi planeta și skybox-ul.

## Decorul stației (`DecorKit.blend`)

Recuzita care face stația să pară locuită, după aceleași reguli ca kitul (1 unitate = 1 stud, câte un obiect pe material, export în `export/<Nume>.fbx`). Codul care le construiește e în `decor_piese.py` (și ca text în fișier); rulează după `kit_unelte`.

| Piesă | Ce e | Originea |
|---|---|---|
| `PlantaPalmier`, `PlantaExtraterestra`, `PlantaCopacel` | plante în ghiveci hexagonal alb cu dungă de neon; cea extraterestră are bulbi luminoși (`Cyan` și `Accent`, mov în Roblox) | centrul bazei ghiveciului |
| `Banca` | bancă de 7 × 2.6, cu spătar și lumină dedesubt | centrul bazei |
| `Consola` | consolă cu pupitru înclinat; ecranul e `Accent` (culoarea zonei, Neon) | centrul bazei; ecranul spre −Y |
| `Lada`, `LadaMica` | lăzi teșite (2 și 1.4), cu dungi de lumină | centrul bazei |
| `Drum` | bucată de drum pe podea, 4 lat × 16 lung (pe Y), cu linii și săgeți spre +Y | mijlocul capătului de la Y = 0; stă pe podea |
| `Luminator` | luminator de 16 × 16 pentru acoperiș: ramă, geam, grinzi în cruce | colțul grilei; se pune în locul unei plăci `Tavan` |
| `Asteroid1..3` | roci low-poly pentru exterior (6 studs; se scalează în Studio) | jos, la mijloc |

Materiale noi: `St_Frunza` (#2E7D46), `St_Frunza2` (#57A85E), `St_Trunchi` (#6B4A32), `St_Pamant` (#3A2A20), `St_Roca` (#5E554F) — toate SmoothPlastic; `St_Zona` = placa drumului, în culoarea zonei, mai închisă.

**Cerul:** scena `Cer` din același fișier randează nebuloasa în 6 imagini (`export/cer/Skybox*.png`, 1024²), puse în `Lighting.CerNebuloasa`. Imaginile nu au text (Roblox respinge imaginile cu adrese web).

`Machete.blend` are macheta nucleului (o bucată de 80 × 48 cu poarta Scan Lab) cu toate îmbunătățirile, pe colecții (`Imb1_Drumuri`, `Imb2_Acoperis`, `Imb4_Decor`, `Imb5_Lumina`, `Imb6_Spatiu`); randările sunt în `art/previzualizari/macheta_*.png`.

## Kitul hărții de acum (placa de circuit)

Piesele 3D din care e asamblată harta de acum. Harta are forma unei plăci de circuit: hubul e procesorul, zonele sunt componentele, iar drumurile sunt traseele.

| Fișier | Ce este |
|---|---|
| `KitHarta.blend` | Sursa editabilă (Blender 5.2). |
| `KitHarta.fbx` | Exportul pentru Roblox Studio (Import 3D). |

| Obiecte | Rol pe hartă |
|---|---|
| `Cip_Corp`, `Cip_Panou`, `Cip_Pini`, `Cip_Linii`, `Cip_Neon` | Hubul: procesorul de 44 × 44 studs. Pinii lasă goluri pe laturi, pe unde pleacă traseele spre zone (la mijloc pe N/S, la ±12 pe V/E). `Cip_Neon` e punctul „pin 1” din colț, adică punctul din logo. |
| `Soclu_Corp`, `Soclu_Inel`, `Soclu_Platou` | Vitrina din mijlocul hubului, pe care stă robotul copilului. |
| `Poarta_Rama`, `Poarta_Neon` | Poarta unei zone: parantezele de colț din logo (└ jos-stânga, ┐ sus-dreapta). `Poarta_Neon` se aprinde când zona e deblocată. |
| `Decor_Condensator`, `Decor_Rezistor`, `Decor_CipMic` | Decor de circuit, împrăștiat pe placă. |

## Convenții (pentru ambele kituri)

- 1 unitate Blender = 1 stud Roblox; Z în sus în Blender (Y în sus în Roblox).
- Culorile finale se pun în Studio (piesele neon primesc materialul Neon).
- La import în Studio: **Scale Unit = Stud, Scale Factor = 0.01** (FBX-ul din Blender e în centimetri), Anchored bifat, Merge Meshes debifat.
- În Roblox fiecare MeshPart primește o singură culoare: o piesă cu mai multe culori trebuie separată pe obiecte în Blender.
- Kitul vechi are în total ~9.200 de triunghiuri, pentru telefoane slabe.

> `ConTrafic.fbx` este modelul „Con” din Blender. În Windows, un fișier nu se poate numi `Con`; dacă îl exporți din nou, redenumește-l.

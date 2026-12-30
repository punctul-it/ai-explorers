# Dot, mascota Punctul IT

Modelul 3D al lui Dot, helper-ul din joc, făcut după ilustrațiile Punctul IT.

| Fișier | Ce este |
|---|---|
| `Dot.blend` | Sursa editabilă (Blender 5.2). Modifică aici, apoi exportă din nou. |
| `Dot.fbx` | Exportul vechi, fără schelet (piese rigide). |
| `DotRig.fbx` | Exportul cu schelet (rig), pentru animații în Roblox Studio. |

## Rig-ul (scheletul `DotRig`)

Toate piesele sunt legate de un schelet cu 13 oase, ca Dot să poată fi animat cu Animation Editor din Studio:

- `Radacina` → `Corp` (corpul, ecranul, rama, logo-ul) → `Bila` (sfera de dedesubt)
- pe fiecare braț (`_D` și `_S`): `Umar` → `Brat1` → `Brat2` → `Brat3` → `Palma`

Atenție la nume: când un os are același nume ca o piesă (`Corp`, `Bila`, `Umar_D`...), importerul din Studio face din el o articulație Motor6D a piesei, nu un Bone. E bine pentru corp și umeri (fața de pe `Ecran` se mișcă odată cu corpul), dar mâna trebuie să urmeze oasele brațului, de aceea osul ei se numește `Palma`, nu `Mana`.

Brațul se îndoaie lin la articulații (pe inelele 1, 3 și 5). Inelele rămân rigide și se rotesc pe jumătate la îndoituri, ca niște cotiere. Mâna, umărul și bila sunt rigide.

Ponderile (weights) sunt calculate dintr-un script, după poziția fiecărui vârf de-a lungul brațului, nu pictate de mână. Dacă schimbi forma brațului, refă-le la fel.

## Piese

Fiecare piesă e un obiect separat, ca să poată fi animată și recolorată în Roblox:

- `Corp`: corpul alb, în formă de triunghi rotunjit
- `Rama`, `Ecran`: rama deschisă la culoare și ecranul negru pe care apar fețele (în Roblox, fețele sunt imagini afișate pe `Ecran`)
- `Umar_S`, `Umar_D`: umerii negri
- `Brat_S`, `Brat_D`: brațele segmentate
- `Mana_S`, `Mana_D`: mâinile, cu palma închisă și încheieturi deschise la culoare
- `Bila`: sfera neagră de sub corp
- `Logo`: logo-ul Punctul IT de pe burtă (parantezele de colț și punctul)

## Măsuri

- 1 unitate Blender = 1 stud Roblox. Corpul are aproximativ 3,4 × 2,85 studs.
- La import în Studio: **Scale Unit = Stud, Scale Factor = 0.01** (FBX-ul din Blender e în centimetri), Anchored bifat, Merge Meshes debifat.
- Fața lui Dot e spre -Y în Blender (vederea Front).
- Aproximativ 11.800 de triunghiuri în total, ca să meargă bine și pe telefoane slabe.

Proporțiile sunt măsurate din ilustrațiile oficiale (1920 px lățime; corpul între y = 435 și y = 1150).

# Construirea Stației Neuron

Harta „Stația Neuron” (vezi `art/harta/`) e asamblată în Studio din kitul modular `art/harta/StatiaKit.fbx`.

## Pașii

1. **Importul kitului:** File → Import 3D → `art/harta/StatiaKit.fbx`, cu Scale Unit = Stud și Scale Factor = 1 (kitul e exportat fără unități; File Dimensions trebuie să arate cam 174 × 17 × 18). Anchored bifat, Merge Meshes debifat.
2. **Pregătirea kitului:** pivotul fiecărei piese devine originea ei din Blender, iar materialele se pun după sufix (`_Alb`, `_Gri`, `_Bleumarin`, `_Cyan`, `_Sticla`, `_Accent`). Kitul ajunge în `ServerStorage.KitStatie`.
   - **Sasul (`PereteTunel`)** e peretele prin care intră un tunel într-o cameră. Golul are forma tunelului, deci benzile rulante trec direct pe ușă. Se importă separat din `art/harta/export/PereteTunel.fbx`.
   - **Coliziunea** pieselor cu goluri (sasul și tunelul) nu vine din mesh, pentru că Roblox o aproximează cu un „înveliș” care poate astupa golul. Mesh-urile lor au `CanCollide = false`, iar coliziunea e dată de piese invizibile numite `Coliziune`: la sas, doi stâlpi și buiandrugul; la tunel, podeaua, doi pereți și tavanul (ca să nu se poată sări prin sticlă).
   - La import, Roblox întoarce axele: X din Blender devine -X, Y devine Z, iar Z devine Y.
3. **Construcția:** `ConstruiesteStatia.lua` (se rulează în Studio, în Edit) face nucleul, tunelurile cu benzi rulante, modulele, panourile cu numele zonelor, luminile și ușa încuiată a Arenei. Poate fi rulat din nou oricând; șterge tot din `Workspace.StatiaNeuron`, în afară de `Spatiu`.
4. **Mutarea lecțiilor:** fiecare stație din `Workspace.Statii` e mutată doar prin translație în centrul modulului ei (atributul `Centru` al modulului), cu podeaua veche (y = 1) adusă la podeaua nouă (y = 300). `Intrare` ajunge chiar după ușa modulului, cu fața spre interior; serverul dă întrebarea „Vrei să începi?” doar celor care intră, nu și celor care ies. `Iesire`, unde copilul e adus după lecție, e în modul, lângă ușă: 6 studs înăuntru și 12 într-o parte, pe un loc liber, cu fața spre tunel. Fiecare modul are și atributul `Culoare` (culoarea zonei), folosit de săgețile de pe benzi (`StarterPlayerScripts/Harta/Benzi.lua`). Stațiile nu se rotesc: Cursa pe comenzi se bazează pe direcțiile lumii.
5. **Nucleul de energie:** `StatiaNeuron.Miez` are soclul, coloana, punctul mare din logo (lumină cyan) și mascota Dot, luate de pe hub-ul vechi.
6. **Spațiul:** `StatiaNeuron.Spatiu` are planeta (o bilă albastră plus o coajă ForceField pentru atmosferă) și luna. Cerul e `Lighting.Spatiu`, în care s-au copiat doar texturile unui skybox din Creator Store (modelul original avea scripturi suspecte, deci nu a fost păstrat).

## Rezerve

- Harta veche (placa de circuit, `Schita`, și `Baseplate`) e în `ServerStorage.HartaVeche`.
- Cerul și efectele vechi sunt în `ServerStorage.LuminaVeche`.

## Lumina

Brightness 0.7, ExposureCompensation -0.9, Ambient (60, 68, 88), OutdoorAmbient (85, 95, 118), Bloom cu Threshold 2.4. Cu mai multă lumină, podelele albe se ard.

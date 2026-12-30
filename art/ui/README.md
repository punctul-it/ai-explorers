# Iconițele din interfață

Iconițele sunt obiecte 3D simple, randate în Blender ca PNG-uri transparente, ca să arate la fel ca lumea din joc (aceleași materiale și aceeași lumină).

- `Iconite.blend`: scena „Iconite”, câte o colecție `Ic_<Nume>` pentru fiecare iconiță, cu materialele stilului Punctul IT: `Ic_Alb`, `Ic_Bleumarin`, `Ic_Cyan` (luminos).
- `randeaza_iconite.py`: randează toate colecțiile `Ic_*` în `iconite/<Nume>.png` (512x512). Camera se așază singură, mereu din aceeași direcție.
- `iconite/`: PNG-urile randate.

## Cum faci o iconiță nouă

1. Deschide `Iconite.blend`, fă o colecție `Ic_<Nume>` în scena „Iconite” și modelează iconița lângă origine, folosind cele trei materiale.
2. Rulează `randeaza_iconite.py` (Scripting > Open > Run, sau `blender -b art/ui/Iconite.blend --python art/ui/randeaza_iconite.py`).
3. Urcă PNG-ul pe Roblox (Asset Manager > Import în Studio) și pune id-ul primit acolo unde e folosit.

## Unde sunt folosite

| Iconiță | Folosită pentru | Id Roblox |
|---|---|---|
| Scan | statistica Scan | rbxassetid://140345652420432 |
| Brain | statistica Brain | rbxassetid://133940681748002 |
| Balance | statistica Balance | rbxassetid://74955569769979 |
| Precision | statistica Precision | rbxassetid://75038156997240 |
| Shield | statistica Shield | rbxassetid://87701571419030 |
| Robot | butonul „Robot” din meniu (deschide Atelierul) | rbxassetid://97803363916363 |
| Stats | butonul „Stats” din meniu (deschide statisticile) | rbxassetid://89218416312631 |
| FilaCap | fila „Cap” din Atelier | rbxassetid://100807317448257 |
| FilaFata | fila „Față” din Atelier | rbxassetid://111684685952840 |
| FilaCorp | fila „Corp” din Atelier | rbxassetid://79514729210668 |
| FilaMers | fila „Mers” din Atelier | rbxassetid://128334566712326 |
| FilaAntena | fila „Antenă” din Atelier | rbxassetid://95733962501358 |
| FilaCuloare | fila „Culoare” din Atelier | rbxassetid://85731060001091 |
| Salut | butonul de emote „Salut” din lobby | rbxassetid://121407093794675 |
| Dans | butonul de emote „Dans” din lobby | rbxassetid://80396480775463 |
| Salt | butonul de emote „Salt” din lobby | rbxassetid://81433963801048 |
| FilaAccesoriu | fila „Extra” (accesorii) din Atelier | rbxassetid://88838136675060 |
| Lacat | lacătul de pe piesele-recompensă încă blocate, în Atelier | rbxassetid://128891942508854 |
| Sunet | butonul „Sunet” din meniu: totul pornit | rbxassetid://87257067714575 |
| FaraMuzica | butonul „Sunet”: doar efectele (eticheta EFECTE) | rbxassetid://100372134851021 |
| FaraSunet | butonul „Sunet”: liniște (eticheta MUT) | rbxassetid://140086136555127 |

Id-urile statisticilor sunt în `game/src/ReplicatedStorage/Shared/Config.lua` (`Config.Statistici`, câmpul `Iconita`). Celelalte sunt puse direct în Studio, pe `Iconita` din `StarterGui.Meniu.Butoane.*`, `StarterGui.Emote.Butoane.*` și `StarterGui.Atelier.Panou.File.*`; ale emote-urilor sunt și în `Harta/Lobby.lua` (iconița care urcă deasupra robotului).

Iconițele emote-urilor (Salut, Dans, Salt), FilaAccesoriu și Lacat sunt modelate din cod de `iconite_emote.py` (`blender -b art/ui/Iconite.blend --python art/ui/iconite_emote.py`): le face, le randează și salvează fișierul.

Cele trei iconițe ale butonului Sunet sunt făcute de `iconite_sunet.py` (difuzor cu unde / o undă / X), la fel ca mai sus. Id-urile lor sunt în `UI/SunetMeniu.lua`.

Paleta (FilaCuloare) mai folosește patru materiale colorate: `Ic_Rosu`, `Ic_Galben`, `Ic_Verde`, `Ic_Albastru`.

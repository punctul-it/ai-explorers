# StartONG AI Roblox

**AI Explorers**: joc educațional despre inteligența artificială pe Roblox, pentru copii de
8–16 ani. Asociația TAB și Punctul IT · Start ONG 2026 · Buzău.

Fiecare copil antrenează propriul robot în cinci săli ale Stației Neuron. Fiecare sală e un
minijoc despre o idee reală din AI. Robotul nu folosește niciun AI din afară: toți algoritmii
sunt scriși în Luau, în `game/src`, ca să poată fi citiți.

**Vrei să pornești jocul? Începe cu [PORNIRE.md](PORNIRE.md).** Cum e făcut: [game/README.md](game/README.md).

## Structură

```
default.project.json   proiectul Rojo (în rădăcină, ca să-l găsească extensia VS Code)
arena.project.json     proiectul Rojo pentru Arena (alt place)
game/     codul jocului (Luau), sincronizat în Roblox Studio cu Rojo
arena/    codul Arenei (quiz pentru 2–10 copii)
art/      modelele din Blender (Dot, piesele hărții)
tools/    scripturi ajutătoare (de ex. tabelul de feedback de la ateliere)
```

## Reguli

- **Codul** se scrie doar în `game/src` și ajunge în Studio prin Rojo. Nu edita scripturile direct în Studio — Rojo le suprascrie.
- **Harta, modelele și UI-ul** se construiesc în Studio (Team Create). Nu sunt în Git; istoricul îl păstrează Roblox.
  - UI-ul stă în `StarterGui` (vizibil în editor, ca să poată fi ajustat); codul doar îl găsește după nume. Numele pe care se bazează codul sunt scrise în comentariul de la începutul fiecărui modul din `game/src/StarterPlayerScripts/UI`.
  - Modelele: robotul în `ServerStorage.Modele`, obiectele din lecții în `ReplicatedStorage.Modele.Obiecte`, stațiile în `Workspace.Statii`.
  - Totul se gândește întâi pentru telefon (landscape): butoane de cel puțin 44 px, nimic important în colțurile de jos (thumbstick și săritură).
- **Secretele** nu intră niciodată în repo și nici în place (place-ul poate fi descărcat de oricine). Linkul și cheia tabelului de feedback stau într-un DataStore al jocului (vezi `Services/FeedbackService.lua`).
- `main` este mereu o versiune care funcționează.

## Pornire

Joc:

```
aftman install
rojo serve
```

Sau în VS Code: Ctrl+Shift+P → `Rojo: Open menu` → `default.project.json`.

Apoi în Studio: pluginul Rojo → portul **34873** → Connect.


## Logo-urile nu se refolosesc

Logo-urile și numele Start ONG, Kaufland, Act for Tomorrow, Asociația TAB și Punctul IT apar în joc
doar pentru că proiectul a fost făcut împreună cu ei. **Nu sunt open source și nu ai voie să le
folosești.** Dacă publici o versiune a ta, scoate-le din joc.

## Licență

Cod: MIT. Modele, imagini și texte: CC BY 4.0. Detalii și excepții: [LICENTE.md](LICENTE.md).

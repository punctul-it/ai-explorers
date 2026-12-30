# AI Explorers: codul jocului

> **In English, in short:** AI Explorers is a free educational Roblox game that teaches
> children aged 8–16 how artificial intelligence learns. Each child trains their own robot in
> five rooms of a space station. Every room is a mini-game built around one real AI idea
> (training data, learning from examples, fairness, planning, spam filters). The code and its
> comments are in Romanian. This file explains how it is organised; the comment at the top of
> every module explains what that module does and why.

Joc educațional despre inteligența artificială, pe Roblox, pentru copii de 8–16 ani. L-au făcut
Asociația TAB și Punctul IT din Buzău, prin programul Start ONG 2026 (lansat de Kaufland România
și implementat de Asociația Act for Tomorrow). Ideile și testele copiilor de la ateliere au
schimbat jocul de la o săptămână la alta.

Jocul nu folosește niciun AI „din afară”: tot ce face robotul (k-NN, Naive Bayes, arbori de
decizie, AdaBoost, algoritmi genetici...) e scris aici, în Luau, ca să poată fi citit.

## Cum se joacă

Copilul primește un robot pe care și-l construiește în **Atelier** (cap, față, corp, mers,
antenă, accesoriu, culoare). Stația Neuron are un nucleu și cinci săli:

| Sala | Mecanica (cod) | Ce învață copilul |
|---|---|---|
| Scan Lab | `SaculDeExemple` | un AI știe doar ce i-ai arătat: datele de antrenament contează |
| Brain Gym | `GasesteMa` | robotul învață din exemple, nu ține minte pe de rost |
| Balance Park | `TurnulDezechilibrat` | date dezechilibrate înseamnă un AI nedrept |
| Precision Track | `CursaPeComenzi` | instrucțiuni precise, pas cu pas |
| Shield Base | `ZidulDeSpam` | cum filtrează un AI păcălelile și spamul |

Plus **Arena**, un quiz pentru 2–10 copii, ca la Kahoot (alt place, în `arena/src`).

Fiecare nivel trece prin aceleași etape (`Mecanici/Etape.lua`, pe server și pe client):

1. **Misiune**: numele ideii și câteva replici (robotul, Dot);
2. **Învață**: Dot face o greșeală demonstrativă, robotul greșește „din date”, copilul repară;
3. **Test**: nivelul propriu-zis;
4. **Card**: la prima trecere, copilul primește cardul ideii în AI Dex.

Stelele (1–3 pe nivel) cresc statisticile robotului (Scan, Brain, Balance, Precision, Shield și
OVR) și deblochează piese în Atelier. Unele piese se deblochează după numărul de stele, altele
după un nivel anume din fiecare sală (`Config.Robot.Piese`).

## Unde e fiecare lucru

Codul e în `game/src` și ajunge în Roblox Studio cu [Rojo](https://rojo.space). Restul (harta,
interfața, modelele, Dot) e construit direct în Studio și stă în place. Codul le găsește după
nume; numele de care depinde fiecare modul sunt scrise în comentariul de la începutul lui.

```
game/src/
  ReplicatedFirst/        ecranul de încărcare
  ReplicatedStorage/
    Shared/               setări comune (Config), cardurile de concept, opțiunile de feedback
    Remotes/              evenimentele dintre client și server
  ServerScriptService/    tot calculul (clientul doar arată)
    Main.server.lua       pornește serviciile, fiecare separat
    Services/             profilul (DataService), robotul, lecțiile, cardurile, statisticile
    Mecanici/             cele cinci jocuri și „creierele” robotului (un algoritm pe fișier)
    Lectii/               nivelurile fiecărui joc, ca tabele (ușor de schimbat)
  StarterPlayerScripts/   doar pe client
    Main.client.lua       pornește tot ce e pe client
    Mecanici/             partea vizibilă a fiecărui joc (animații, obiecte)
    UI/                   ecranele (lecția, Atelier, AI Dex, Stats, rezultatul...)
    Harta/                viața din stație (lumini, holograme, indicatoare)
    Cutscene/             intro-ul și motorul de cutscene-uri
```

Regula de bază: **serverul decide, clientul arată**. Răspunsurile corecte, punctele și
deblocările se calculează pe server; clientul trimite doar ce a apăsat copilul, iar serverul
verifică totul (valori permise, cât de des).

## Cum îl pornești la tine

Ai nevoie de Roblox Studio și de [Aftman](https://github.com/LPGhatguy/aftman) (instalează
Rojo în versiunea din `aftman.toml`).

1. Deschide `AI-Explorers.rbxl` în Studio (vezi [PORNIRE.md](../PORNIRE.md)). Acolo sunt harta,
   interfața și modelele.
2. În folderul repo-ului:
   ```
   aftman install
   rojo serve
   ```
3. În Studio: pluginul Rojo → portul **34873** → **Connect**. Codul din `game/src` intră în place.
4. **Play**. Atribute utile pe Workspace:
   - `InvataMereu` / `IntroMereu`: partea „Învață” și intro-ul la fiecare intrare (merg și în
     jocul publicat; la ateliere, pe conturi refolosite, le pornim);
   - doar în Studio (în jocul publicat nu fac nimic): `ToateNivelurile = true` (alegi orice
     nivel), `ProfilNou = true` (pornești ca un jucător nou), `TestAvansAutomat = 1.2`
     (replicile lui Dot trec singure, după atâtea secunde).

Profilurile se salvează în DataStore. Ca să meargă și în Studio, pornește în Game Settings →
Security → **Enable Studio Access to API Services**. Fără el, jocul merge, dar nu salvează.

### Ce nu vine cu place-ul

- **Feedbackul de la ateliere** merge la un tabel Google (`tools/feedback`). Linkul și cheia
  stau într-un DataStore al jocului nostru, deci într-o copie lipsesc: feedbackul se păstrează
  doar în DataStore-ul copiei. E normal.
- **Siglele Start ONG și Kaufland** (stickerele din Atelier) sunt ale partenerilor și nu intră
  sub licența codului. Într-un joc al tău, scoate-le din `Config.Robot.Piese` (Sticker).

## Dacă vrei să schimbi ceva

- **Un nivel nou**: adaugă-l în tabelul sălii din `ServerScriptService/Lectii` (de ex. `Sac.lua`).
  Câmpurile sunt explicate în comentariul fișierului.
- **O piesă nouă de robot**: construiește modelul în Studio, în
  `ReplicatedStorage.Modele.PieseRobot.<categorie>`, apoi adaug-o în `Config.Robot.Piese`.
  Cum se prind piesele de robot e scris în `Services/AsamblareRobot.lua`.
- **Un card de concept**: `ReplicatedStorage/Shared/Carduri.lua`.
- **Textele pentru copii**: scurte, la persoana a 2-a, ca un prieten. O greșeală a robotului se
  explică prin date („a văzut doar...”), niciodată „robotul e prost”.


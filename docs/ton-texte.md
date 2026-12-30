# Cum scriem textele din joc

Orice text pe care îl vede copilul (ce spune robotul, sarcinile, explicațiile de la final, panourile) trebuie să sune a **joc**, nu a manual. Gândește-te la un prieten care comentează un meci.

## Reguli

- **Scurt.** O idee pe propoziție. Dacă se poate spune în 8 cuvinte, nu folosi 20.
- **Persoana a 2-a, direct.** „I-ai dat doar mingi”, nu „Setul de antrenare a conținut exclusiv mingi”.
- **Cu energie.** Exclamații, reacții („Ups!”, „Pleosc!”, „La fix!”), glume ușoare.
- **Lecția rămâne clară.** Tonul se schimbă, conceptul nu. Fiecare explicație spune ce s-a întâmplat și de ce.
- **Greșeala vine din date, nu din robot.** Niciodată „robotul e prost” sau „inamicul e rău”. Spunem ce a lipsit: „N-ai pus niciun măr verde în sac!”, „Un tip de inamic a primit prea puține exemple”.
- **Emoji rar.** Unul, doar dacă adaugă ceva, și verificat în Studio (nu toate se afișează).
- **Stilul „Detaliat”** (ales de copil) poate fi mai lung și poate numi termenul real (generalizare, bias, halucinație), dar tot pe același ton.

## Exemple

| Nu așa | Ci așa |
|---|---|
| Robotul a recunoscut corect 2 din 4. A văzut doar mingi, așa că acum crede că orice e o minge. | 2 din 4. I-ai dat doar mingi, așa că acum vede mingi peste tot! Bagă-i în sac și altceva. |
| Robotul a mers exact unde i-ai spus, iar acolo era gol. | Pleosc! A mers fix unde i-ai zis, iar acolo era gol. |
| Cel mai bun la: Creier (33). Cel mai slab la: Fair Play. | Punctul forte: Brain 33. Punctul slab: Balance. Dă o tură prin Balance Park! |

## Numele din joc

Statisticile robotului și zonele au nume în engleză, în stil gaming:

| Zona (subiectul din AI) | Numele zonei | Statistica |
|---|---|---|
| Date | Scan Lab | Scan |
| Antrenare | Brain Gym | Brain |
| Bias | Balance Park | Balance |
| Prompt | Precision Track | Precision |
| Siguranță | Shield Base | Shield |
| Toate | | OVR (ratingul general) |

Numele sunt în `game/src/ReplicatedStorage/Shared/Config.lua` (`Config.Zone`, `Config.Statistici`); etichetele mari de pe hartă sunt în Studio (`EtichetaZona`).

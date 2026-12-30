# Feedback de la workshopuri

Copiii notează jocurile, bifează ce nu le-a plăcut și pot scrie un mesaj scurt (butonul FEEDBACK din meniu, tasta F). Feedback-ul și rezultatele nivelurilor ajung în tabelul Google „StartONG AI – feedback workshop”, din Drive, folderul 27_Vlad / StartONG.

| Tab | Ce are |
|---|---|
| Feedback | un rând pe feedback: data, contul Roblox, copilul (îl completezi tu), notele pe jocuri, ce nu i-a plăcut, mesajul |
| Activitate | un rând pe nivel jucat: contul, jocul, nivelul, punctele, cardul primit |
| Rezumat | se calculează singur: nota medie pe joc și de câte ori a fost bifată fiecare variantă |

Tabelul se descarcă ca Excel din Fișier > Descarcă > Microsoft Excel (.xlsx).

## Siguranță

- Nu cerem nume: jocul trimite doar numele contului Roblox. Copilul îl treci tu, de mână, în coloana galbenă.
- Mesajul liber trece prin filtrul Roblox (`TextService`) înainte de orice și nu apare niciodată în joc.
- Serverul primește doar note 1–5 și variante din `Shared/FeedbackOptiuni`, maximum 200 de caractere, un feedback pe minut și 5 pe sesiune.
- Linkul scriptului și cheia lui stau în place, în `ServerStorage.FeedbackUrl`, nu în cod.
- Fiecare feedback se păstrează și în DataStore-ul „Feedback”, ca rezervă.

## Instalare (o singură dată)

1. Mergi pe **script.new** (un proiect Apps Script nou, în contul cu tabelul).
2. Șterge ce e acolo și lipește tot fișierul `Feedback.gs`. Nu trebuie schimbat nimic în cod; cheia se generează singură.
3. **Deploy > New deployment**, tipul **Web app**:
   - Execute as: **Me**
   - Who has access: **Anyone** (oricine poate doar trimite rânduri, și numai cu cheia; tabelul rămâne privat)

   Apasă **Deploy** și acceptă permisiunile (la „Google hasn't verified this app”: Advanced > Go to ...).
4. Alege funcția **linkPentruRoblox** și apasă **Run**. În Execution log apare cheia.
5. În Roblox Studio, la **ServerStorage > FeedbackUrl** (un StringValue):
   - **Value** = **Web app URL** din **Deploy > Manage deployments** (începe cu `https://script.google.com/macros/s/AKfy` și se termină în `/exec`). Nu folosi linkul de test, care se termină în `/dev`: cere logare și jocul primește eroarea 401.
   - atributul **Cheie** = cheia de la pasul 4.

   Salvează și publică place-ul.
   ServerStorage nu ajunge niciodată la jucători, iar linkul nu intră în repo (Rojo nu atinge ServerStorage).
6. În **File > Experience Settings > Security** trebuie pornite **Allow HTTP Requests** și, pentru DataStore-ul de rezervă în Studio, **Enable Studio Access to API Services**.

Nu e nevoie de Roblox Secrets: Apps Script răspunde printr-o redirecționare spre alt domeniu (`script.googleusercontent.com`), iar Roblox nu lasă un secret să treacă pe alt domeniu.

Dacă modifici `Feedback.gs`, implementează din nou (Implementare > Gestionează implementările > editează > Versiune nouă); linkul rămâne același.
